"""通しテスト（app_flow_test.dart）の実行: データ投入 → 端末の時間帯変更 → テスト → 端末の設定を戻す。

使い捨てのDBに対して起動した Spring API が2つ必要（2つ目は分析APIに接続できない設定）。
E-22 はアクセストークンの期限切れを待つため、1つ目は JWT_ACCESS_TOKEN_EXPIRATION_MINUTES=1 で起動する。
連続してログインするため、2つとも AUTH_RATE_LIMIT_PER_ACCOUNT と AUTH_RATE_LIMIT_PER_IP を 100000 で起動する。
日付の境界を確認するため、日本時間 21 時までに実行する。

    python app/integration_test/run.py --port 18081 --analysis-down-port 18084 \
        --psql "docker exec -i daipetto-postgres psql -U <user> -d <使い捨てDB>"
"""
import argparse
import datetime as dt
import json
import os
import secrets
import shlex
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument('--port', type=int, required=True)
parser.add_argument('--analysis-down-port', type=int, required=True)
parser.add_argument('--psql', required=True)
parser.add_argument('--device', default='emulator-5554')
args = parser.parse_args()

SUFFIX = time.strftime('%m%d%H%M%S')
PASSWORD = 'Aa1' + secrets.token_hex(8)  # 実行ごとに作る試験用の値
TODAY = dt.datetime.now(dt.timezone(dt.timedelta(hours=9))).date()


def psql(sql):
    result = subprocess.run([*shlex.split(args.psql), '-v', 'ON_ERROR_STOP=1', '-At'],
                            input=sql, capture_output=True, encoding='utf-8')
    if result.returncode:
        sys.exit(result.stderr)
    return result.stdout.strip()


def day(offset):
    return str(TODAY + dt.timedelta(days=offset))


def mail(name):
    return f'app-{name}-{SUFFIX}@example.com'


def call(method, path, body=None, token=None):
    headers = {'Content-Type': 'application/json'}
    if token:
        headers['Authorization'] = 'Bearer ' + token
    request = urllib.request.Request(f'http://127.0.0.1:{args.port}/api/v1{path}',
                                     json.dumps(body).encode() if body is not None else None,
                                     headers, method=method)
    try:
        with urllib.request.urlopen(request, timeout=20) as response:
            return json.loads(response.read() or b'{}').get('data')
    except urllib.error.HTTPError as e:
        sys.exit(f'{method} {path} -> {e.code}')


def register(name, nickname):
    call('POST', '/users', {'email': mail(name), 'password': PASSWORD, 'nickname': nickname})


def login(name):
    return call('POST', '/auth/login', {'email': mail(name), 'password': PASSWORD})['accessToken']


def pet(token, name, **fields):
    return call('POST', '/pets', {'name': name, 'petType': 'DOG', 'neutered': False, **fields}, token)['petId']


def seed():
    """利用者・ペット・記録を作り、別の利用者のペットIDを返す。"""
    register('check', f'check-{SUFFIX}')
    if psql(f"SELECT count(*) FROM users WHERE email = '{mail('check')}';") != '1':
        sys.exit('--port の API は --psql の DB を使っていない。')
    for name in ('uA', 'uB', 'uE', 'uS', 'adm', 'adm2'):
        register(name, f'{name}-{SUFFIX}')
    for i in range(1, 26):
        register(f'page-{i:02d}', f'app-page-{SUFFIX}-{i:02d}')

    token = login('uA')
    birthday = f'{TODAY.year - 1}-{TODAY:%m-%d}' if (TODAY.month, TODAY.day) != (2, 29) else f'{TODAY.year - 1}-02-28'
    pet(token, 'P1', birthDate=birthday, weight=5.5, breed='柴')
    p2, p3 = pet(token, 'P2'), pet(token, 'P3')
    for offset, weight, symptom in ((-20, 4.0, None), (-10, 4.2, 'せき'), (0, 4.4, None)):
        call('POST', f'/pets/{p2}/health-records',
             {'recordedDate': day(offset), 'weight': weight, 'symptom': symptom}, token)
    for target, name, offset in ((p2, 'Rabies', 0), (p3, 'V-past', -1), (p3, 'V-today', 0),
                                 (p3, 'V-next', 1), (p3, 'V-409', 30)):
        call('POST', f'/pets/{target}/vaccinations', {'vaccineName': name, 'scheduledDate': day(offset)}, token)
    rabies = call('GET', f'/pets/{p2}/vaccinations', token=token)[0]['vaccinationId']
    call('PATCH', f'/vaccinations/{rabies}/complete', {'completedDate': day(0)}, token)
    other = pet(login('uB'), 'B-secret')

    def notice(user, title, message, at):
        return ('INSERT INTO notifications(user_id, notification_type, title, message, is_read, created_at) '
                f"SELECT id, 'VACCINATION', '{title}', '{message}', false, '{at}' FROM users WHERE email = '{mail(user)}';")

    psql('\n'.join([
        f"UPDATE users SET role = 'ROLE_SYSTEM_ADMIN' WHERE email IN ('{mail('adm')}', '{mail('adm2')}');",
        f"UPDATE users SET status = 'SUSPENDED' WHERE email = '{mail('page-03')}';",
        f"UPDATE vaccinations SET reminded_date = scheduled_date WHERE pet_id = {p3} AND vaccine_name = 'V-next';",
        notice('uA', '通知-1', 'seed-1', f'{day(0)} 00:30:00'),
        *(notice('uA', f'通知-{i}', f'seed-{i}', f'{day(1 - i)} 10:00:00') for i in range(2, 7)),
        notice('uB', 'B-notice', 'B-message', f'{day(-1)} 10:00:00'),
    ]))
    return other


def adb(*command):
    sdk = os.environ.get('ANDROID_HOME') or Path(os.environ.get('LOCALAPPDATA', ''), 'Android', 'Sdk')
    tool = shutil.which('adb') or str(Path(sdk, 'platform-tools', 'adb'))
    return subprocess.run([tool, '-s', args.device, 'shell', *command],
                          check=True, capture_output=True, text=True).stdout.strip()


if not args.device.startswith('emulator-'):
    sys.exit('端末の時間帯を変えるため、エミュレーターだけで実行する。')
if psql('SELECT current_database();') == 'daipetto' or 8080 in (args.port, args.analysis_down_port):
    sys.exit('開発用の環境（DB daipetto、ポート 8080）には実行しない。使い捨ての環境を指定する。')

other_pet = seed()
zone, auto = adb('getprop', 'persist.sys.timezone'), adb('settings', 'get', 'global', 'auto_time_zone')
try:
    adb('settings', 'put', 'global', 'auto_time_zone', '0')
    adb('cmd', 'alarm', 'set-timezone', 'Etc/GMT+12')
    defines = {
        'API_BASE_URL': f'http://10.0.2.2:{args.port}',
        'ANALYSIS_DOWN_URL': f'http://10.0.2.2:{args.analysis_down_port}',
        'E2E_SUFFIX': SUFFIX,
        'E2E_PASSWORD': PASSWORD,
        'E2E_OTHER_PET_ID': other_pet,
    }
    code = subprocess.run([shutil.which('flutter'), 'test', 'integration_test/app_flow_test.dart', '-d', args.device,
                           *(f'--dart-define={k}={v}' for k, v in defines.items())],
                          cwd=Path(__file__).parent.parent).returncode
finally:
    try:
        adb('cmd', 'alarm', 'set-timezone', zone or 'GMT')
    finally:
        adb('settings', 'put', 'global', 'auto_time_zone', '1' if auto == 'null' else auto)
sys.exit(code)
