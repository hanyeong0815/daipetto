// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get retry => '다시 시도';

  @override
  String get retrying => '다시 시도하는 중…';

  @override
  String get loading => '불러오는 중';

  @override
  String get loadingText => '불러오는 중…';

  @override
  String loadingSection(Object title) {
    return '$title 불러오는 중';
  }

  @override
  String get noData => '데이터가 없습니다.';

  @override
  String get cancel => '취소';

  @override
  String get close => '닫기';

  @override
  String get sending => '전송 중';

  @override
  String get sendingText => '전송 중…';

  @override
  String get processing => '처리 중';

  @override
  String get save => '저장';

  @override
  String get delete => '삭제';

  @override
  String get deleteConfirmOk => '삭제하기';

  @override
  String get discardTitle => '입력한 내용을 버리시겠습니까?';

  @override
  String get discardOk => '버리기';

  @override
  String get listSeparator => '·';

  @override
  String get unset => '미설정';

  @override
  String get notRegistered => '미등록';

  @override
  String get backToHome => '홈으로 돌아가기';

  @override
  String get prev => '이전';

  @override
  String get next => '다음';

  @override
  String get navHome => '홈';

  @override
  String get navPets => '반려동물';

  @override
  String get notifications => '알림';

  @override
  String get accountMenu => '계정 메뉴';

  @override
  String get userManagement => '사용자 관리';

  @override
  String get settings => '설정';

  @override
  String get logout => '로그아웃';

  @override
  String get logoutTitle => '로그아웃하시겠습니까?';

  @override
  String get sessionExpired => '로그인 유효 기간이 만료되었습니다. 다시 로그인해 주세요.';

  @override
  String get withdrawalDone => '탈퇴가 완료되었습니다. 이용해 주셔서 감사합니다.';

  @override
  String get errorSessionChanged => '로그인 상태가 변경되었습니다.';

  @override
  String get errorTimeout => '통신 시간이 초과되었습니다. 잠시 후 다시 시도해 주세요.';

  @override
  String get errorConnection => '서버에 연결할 수 없습니다. 네트워크 상태를 확인해 주세요.';

  @override
  String get errorUnreadable => '서버의 응답을 읽지 못했습니다.';

  @override
  String get errorUnknown => '오류가 발생했습니다. 잠시 후 다시 시도해 주세요.';

  @override
  String get serverAuth001 => '인증에 실패했습니다.';

  @override
  String get serverAuth002 => '이용이 정지된 계정입니다.';

  @override
  String get serverAuth003 => '로그인 정보가 유효하지 않습니다. 다시 로그인해 주세요.';

  @override
  String get serverAuth004 => '로그인 정보가 만료되었습니다. 다시 로그인해 주세요.';

  @override
  String get serverAuth005 => '접근 권한이 없습니다.';

  @override
  String get serverAuth006 => '지원하지 않는 로그인 정보입니다. 다시 로그인해 주세요.';

  @override
  String get serverAuth007 => '시도 횟수가 너무 많습니다. 1분 정도 지난 후 다시 시도해 주세요.';

  @override
  String get serverAuth999 => '인증 중에 오류가 발생했습니다.';

  @override
  String get serverUser001 => '이미 가입된 이메일 주소입니다.';

  @override
  String get checkInput => '입력 내용을 확인해 주세요.';

  @override
  String get serverUser003 => '존재하지 않는 사용자입니다.';

  @override
  String get serverUser005 => '본인 계정의 상태와 권한은 변경할 수 없습니다.';

  @override
  String get serverUser006 => '비밀번호가 올바르지 않습니다.';

  @override
  String get serverUser007 => '시스템 관리자는 탈퇴할 수 없습니다. 권한을 변경한 후에 탈퇴해 주세요.';

  @override
  String get serverUser999 => '사용자 정보를 처리하는 중에 오류가 발생했습니다.';

  @override
  String get serverPet001 => '존재하지 않는 반려동물입니다.';

  @override
  String get serverPet002 => '보호자가 일치하지 않습니다.';

  @override
  String get serverPet999 => '반려동물 정보를 처리하는 중에 오류가 발생했습니다.';

  @override
  String get serverHealth001 => '존재하지 않는 건강 기록입니다.';

  @override
  String get serverNotOwnedPet => '존재하지 않거나 다른 사용자의 반려동물입니다.';

  @override
  String get serverHealth999 => '건강 기록을 처리하는 중에 오류가 발생했습니다.';

  @override
  String get serverNotification001 => '존재하지 않는 알림입니다.';

  @override
  String get serverNotification002 => '본인이 받은 알림이 아닙니다.';

  @override
  String get serverNotification999 => '알림을 처리하는 중에 오류가 발생했습니다.';

  @override
  String get serverVaccination001 => '존재하지 않는 접종 예정입니다.';

  @override
  String get serverVaccination003 => '현재 상태에서는 변경할 수 없습니다.';

  @override
  String get serverVaccination999 => '접종 예정을 처리하는 중에 오류가 발생했습니다.';

  @override
  String get serverAnalysis002 => '기간 지정이 올바르지 않습니다.';

  @override
  String get serverAnalysis003 => '분석 서비스를 이용할 수 없습니다. 잠시 후 다시 시도해 주세요.';

  @override
  String get serverAnalysis999 => '분석 중에 오류가 발생했습니다.';

  @override
  String get serverCommon001 => '존재하지 않는 주소입니다.';

  @override
  String get serverCommon002 => '허용되지 않는 요청 방식입니다.';

  @override
  String get serverCommon003 => '지원하지 않는 요청 형식입니다.';

  @override
  String get serverServer001 => '서버에서 오류가 발생했습니다. 잠시 후 다시 시도해 주세요.';

  @override
  String get emailRequired => '이메일 주소를 입력해 주세요.';

  @override
  String get emailFormat => '이메일 주소 형식으로 입력해 주세요.';

  @override
  String get emailTooLong => '이메일 주소는 255자 이내로 입력해 주세요.';

  @override
  String get passwordRequired => '비밀번호를 입력해 주세요.';

  @override
  String get passwordLength => '비밀번호는 8자 이상 100자 이내로 입력해 주세요.';

  @override
  String get passwordLettersDigits => '비밀번호에는 영문자와 숫자를 모두 넣어 주세요.';

  @override
  String get passwordTooLong => '비밀번호는 72바이트 이내로 입력해 주세요.';

  @override
  String get passwordMismatch => '비밀번호가 일치하지 않습니다.';

  @override
  String get nicknameRequired => '닉네임을 입력해 주세요.';

  @override
  String get nicknameTooLong => '닉네임은 50자 이내로 입력해 주세요.';

  @override
  String get tagline => '소중한 반려동물을 더 소중하게.';

  @override
  String get email => '이메일 주소';

  @override
  String get password => '비밀번호';

  @override
  String get passwordConfirm => '비밀번호 확인';

  @override
  String get passwordHelper => '영문자와 숫자를 포함한 8자 이상';

  @override
  String get showPassword => '비밀번호 표시';

  @override
  String get hidePassword => '비밀번호 숨기기';

  @override
  String get nickname => '닉네임';

  @override
  String get login => '로그인';

  @override
  String get loginFailed => '이메일 주소 또는 비밀번호가 올바르지 않습니다.';

  @override
  String get toRegister => '계정이 없으시면 회원가입';

  @override
  String get agreeRequired => '필수 항목을 확인하고 체크해 주세요.';

  @override
  String get registered => '회원가입이 완료되었습니다. 로그인해 주세요.';

  @override
  String get confirmAge => '만 16세 이상입니다(필수)';

  @override
  String get agreeTerms => '이용약관 동의(필수)';

  @override
  String get readTerms => '이용약관 읽기';

  @override
  String get confirmPrivacy => '개인정보 처리방침을 확인했습니다(필수)';

  @override
  String get readPrivacy => '개인정보 처리방침 읽기';

  @override
  String get registerSubmit => '회원가입 완료';

  @override
  String get backToLogin => '로그인으로 돌아가기';

  @override
  String get terms => '이용약관';

  @override
  String get privacy => '개인정보 처리방침';

  @override
  String get licenses => '라이선스';

  @override
  String get account => '계정';

  @override
  String get withdrawal => '탈퇴';

  @override
  String get withdrawalUnknown =>
      '통신할 수 없어 탈퇴가 완료되었는지 확인하지 못했습니다. 잠시 후 앱을 다시 열어 로그인할 수 있는지 확인해 주세요.';

  @override
  String get withdrawalConfirmTitle => '탈퇴하시겠습니까?';

  @override
  String get withdrawalIrreversible => '탈퇴는 취소할 수 없습니다.';

  @override
  String get withdrawalOk => '탈퇴하기';

  @override
  String get withdrawalErasedHeading => '삭제되는 정보';

  @override
  String get withdrawalErased =>
      '· 이메일 주소, 닉네임, 비밀번호\n· 반려동물의 이름, 품종, 마이크로칩 번호\n· 건강 기록의 증상과 메모\n· 백신 이름\n· 알림';

  @override
  String get withdrawalKeptHeading => '본인과 연결되지 않는 형태로 남는 정보';

  @override
  String get withdrawalKept =>
      '· 반려동물의 종류, 생년월일, 성별, 체중, 중성화 수술 여부\n· 건강 기록의 날짜와 체중\n· 백신 접종 날짜와 상태\n· 계정의 가입일, 탈퇴일, 이용 상태, 권한';

  @override
  String get withdrawalAdmin =>
      '시스템 관리자는 탈퇴할 수 없습니다. 먼저 다른 관리자에게 권한을 일반 사용자로 변경해 달라고 요청해 주세요. 변경된 후에는 다시 로그인해 주세요.';

  @override
  String get roleUser => '일반 사용자';

  @override
  String get roleAdmin => '시스템 관리자';

  @override
  String get statusSuspended => '정지됨';

  @override
  String get statusActive => '이용 중';

  @override
  String adminTarget(Object nickname, Object email) {
    return '대상: $nickname($email)';
  }

  @override
  String get filter => '필터';

  @override
  String get filterRole => '권한';

  @override
  String get filterStatus => '상태';

  @override
  String get allRoles => '모든 권한';

  @override
  String get allStatuses => '모든 상태';

  @override
  String get adminSearch => '이메일·닉네임';

  @override
  String get clearRoleFilter => '권한 필터 해제';

  @override
  String get clearStatusFilter => '상태 필터 해제';

  @override
  String get noUsers => '해당하는 사용자가 없습니다.';

  @override
  String userCount(Object count) {
    return '검색 결과 $count명';
  }

  @override
  String selfName(Object nickname) {
    return '$nickname(본인)';
  }

  @override
  String roleAndStatus(Object role, Object status) {
    return '$role·$status';
  }

  @override
  String registeredOn(Object date) {
    return '가입일 $date';
  }

  @override
  String userActions(Object nickname) {
    return '$nickname 관리 메뉴';
  }

  @override
  String get activateTitle => '정지를 해제하시겠습니까?';

  @override
  String get suspendTitle => '계정을 정지하시겠습니까?';

  @override
  String get activateOk => '정지 해제';

  @override
  String get suspendOk => '정지하기';

  @override
  String get activated => '정지를 해제했습니다.';

  @override
  String get suspended => '계정을 정지했습니다.';

  @override
  String get activateMenu => '정지 해제';

  @override
  String get suspendMenu => '계정 정지';

  @override
  String changeRoleTitle(Object role) {
    return '$role 권한으로 변경하시겠습니까?';
  }

  @override
  String get changeRoleOk => '변경하기';

  @override
  String get roleChanged => '권한을 변경했습니다.';

  @override
  String changeRoleMenu(Object role) {
    return '$role 권한으로 변경';
  }

  @override
  String markAllFailed(Object count, Object error) {
    return '$count건을 읽음으로 표시하지 못했습니다. $error';
  }

  @override
  String get noNotifications => '알림이 없습니다. 백신 접종 예정일이 다가오면 여기로 알려 드립니다.';

  @override
  String get unread => '읽지 않음';

  @override
  String get markAllRead => '모두 읽음으로 표시';

  @override
  String get reminderTitle => '백신 접종 예정';

  @override
  String reminderMessage(Object pet, Object vaccine, Object date) {
    return '$pet의 $vaccine 접종 예정일($date)이 다가오고 있습니다.';
  }

  @override
  String get analysis => '분석';

  @override
  String get analysisDisclaimer =>
      '기록을 바탕으로 한 참고값입니다. 의학적인 진단이 아닙니다. 걱정되는 증상이 있으면 수의사와 상담해 주세요.';

  @override
  String get weightTrend => '체중 변화 추이';

  @override
  String get healthScore => '건강 점수';

  @override
  String get vaccinationSchedule => '백신 접종 예정';

  @override
  String get noWeightData => '아직 체중 기록이 없습니다.';

  @override
  String get addHealthRecord => '건강 기록 추가하기';

  @override
  String latestWeight(Object weight) {
    return '최근 $weight';
  }

  @override
  String weightChange(Object change) {
    return '첫 기록 대비 변화 $change';
  }

  @override
  String get rateUnavailable => '변화율을 계산할 수 없습니다';

  @override
  String changeRate(Object rate) {
    return '변화율 $rate%';
  }

  @override
  String recordList(Object count) {
    return '기록 목록($count건)';
  }

  @override
  String dateAndWeight(Object date, Object weight) {
    return '$date  $weight';
  }

  @override
  String get gradeGood => '양호';

  @override
  String get gradeCaution => '주의';

  @override
  String get gradeWarning => '확인 필요';

  @override
  String get gradeNoData => '데이터 부족';

  @override
  String scorePoints(Object score) {
    return '$score / 100점';
  }

  @override
  String gradeLine(Object grade) {
    return '평가: $grade';
  }

  @override
  String periodLine(Object from, Object to) {
    return '대상 기간 $from ~ $to';
  }

  @override
  String get noScore => '최근 30일간의 건강 기록이 없어 점수를 계산할 수 없습니다.';

  @override
  String get factorWeight => '체중 변화';

  @override
  String factorWeightResult(Object value) {
    return '기간 내 처음과 마지막 체중의 차이는 $value%입니다.';
  }

  @override
  String get factorWeightSkipped => '기간 내 체중 기록이 이틀 치보다 적은 등의 이유로 평가하지 않았습니다.';

  @override
  String get factorWeightRule => '5% 이상 늘거나 줄면 15점, 10% 이상이면 30점을 감점합니다.';

  @override
  String get factorSymptom => '증상 빈도';

  @override
  String factorSymptomResult(Object value) {
    return '증상을 기록한 날은 $value일입니다.';
  }

  @override
  String get factorSymptomSkipped => '기간 내 건강 기록이 없어 평가하지 않았습니다.';

  @override
  String get factorSymptomRule => '하루당 10점(최대 40점)을 감점합니다.';

  @override
  String get factorOther => '기타 항목';

  @override
  String get factorSkipped => '평가하지 않았습니다.';

  @override
  String get noPenalty => '감점 없음';

  @override
  String penalty(Object points) {
    return '감점 $points점';
  }

  @override
  String get noVaccinationHistory => '아직 백신 접종 예정이나 접종 이력이 없습니다.';

  @override
  String get addVaccinationSchedule => '백신 접종 예정 등록하기';

  @override
  String scheduledOn(Object date) {
    return '예정(등록됨) $date';
  }

  @override
  String recommendedOn(Object date) {
    return '권장(지난 접종 1년 후) $date';
  }

  @override
  String overdueLine(Object due) {
    return '기한 초과: $due';
  }

  @override
  String lastCompleted(Object date) {
    return '지난 접종일 $date';
  }

  @override
  String chartLabel(
    Object count,
    Object firstDate,
    Object lastDate,
    Object first,
    Object latest,
    Object min,
    Object max,
  ) {
    return '체중 변화 그래프. $count건, $firstDate부터 $lastDate까지. 처음 $first, 최근 $latest, 최소 $min, 최대 $max.';
  }

  @override
  String daysOverdue(Object days) {
    return '$days일 지남';
  }

  @override
  String get today => '오늘';

  @override
  String daysLeft(Object days) {
    return '$days일 남음';
  }

  @override
  String get healthRecords => '건강 기록';

  @override
  String get addRecord => '기록 추가';

  @override
  String get editRecord => '기록 수정';

  @override
  String get deleteRecordTitle => '이 기록을 삭제하시겠습니까?';

  @override
  String deleteRecordMessage(Object date) {
    return '$date 기록을 삭제합니다. 되돌릴 수 없습니다.';
  }

  @override
  String get recordDeleted => '기록을 삭제했습니다.';

  @override
  String get noHealthRecords => '아직 건강 기록이 없습니다.\n‘기록 추가’에서 등록할 수 있습니다.';

  @override
  String editRecordOn(Object date) {
    return '$date 기록 수정';
  }

  @override
  String deleteRecordOn(Object date) {
    return '$date 기록 삭제';
  }

  @override
  String weightColon(Object weight) {
    return '체중: $weight';
  }

  @override
  String symptomColon(Object symptom) {
    return '증상: $symptom';
  }

  @override
  String memoColon(Object memo) {
    return '메모: $memo';
  }

  @override
  String get weightKeep => '저장된 체중은 삭제할 수 없습니다. 값을 입력해 주세요.';

  @override
  String get weightRange => '체중은 0~999.99(소수점 이하 2자리까지)의 숫자로 입력해 주세요.';

  @override
  String get recordNeedsValue => '체중, 증상, 메모 중 하나는 입력해 주세요.';

  @override
  String get recordSaved => '기록을 저장했습니다.';

  @override
  String get date => '날짜';

  @override
  String get weightOptional => '체중(선택)';

  @override
  String get symptomOptional => '증상(선택)';

  @override
  String get memoOptional => '메모(선택)';

  @override
  String get symptomTooLong => '증상은 255자 이내로 입력해 주세요.';

  @override
  String get memoTooLong => '메모는 1000자 이내로 입력해 주세요.';

  @override
  String get pickDate => '날짜 선택';

  @override
  String greeting(Object name) {
    return '안녕하세요, $name님!';
  }

  @override
  String get ownerFallback => '보호자';

  @override
  String get appIntro => 'Daipetto는 반려동물의 건강 기록과 백신 접종 예정을 한곳에서 관리하는 앱입니다.';

  @override
  String get registerPet => '반려동물 등록하기';

  @override
  String get healthSummaryHeading => '건강 기록';

  @override
  String get myPets => '내 반려동물';

  @override
  String get vaccinationsPartialFailure => '일부 백신 접종 예정을 불러오지 못했습니다.';

  @override
  String petVaccine(Object pet, Object vaccine) {
    return '$pet: $vaccine';
  }

  @override
  String plannedDate(Object date) {
    return '예정일 $date';
  }

  @override
  String get loadingVaccinations => '백신 접종 예정 불러오는 중';

  @override
  String get noVaccinations => '백신 접종 예정이 없습니다.';

  @override
  String showMorePets(Object count) {
    return '나머지 $count마리의 기록 보기';
  }

  @override
  String healthLoadFailed(Object error) {
    return '건강 기록을 불러오지 못했습니다. $error';
  }

  @override
  String get loadingHealth => '건강 기록 불러오는 중';

  @override
  String get noHealthSummary => '아직 건강 기록이 없습니다.';

  @override
  String get noChange => '지난번과 변화 없음';

  @override
  String weightDiff(Object diff) {
    return '지난번 대비 $diff';
  }

  @override
  String get noWeightRecord => '아직 체중 기록이 없습니다.';

  @override
  String weightOn(Object weight, Object date) {
    return '체중 $weight($date)';
  }

  @override
  String symptomOn(Object symptom, Object date) {
    return '증상 $symptom($date)';
  }

  @override
  String unreadLoadFailed(Object error) {
    return '알림을 불러오지 못했습니다. $error (눌러서 다시 시도)';
  }

  @override
  String get checkingNotifications => '알림 확인 중…';

  @override
  String unreadCount(Object count) {
    return '읽지 않은 알림 $count건';
  }

  @override
  String get typeDog => '개';

  @override
  String get typeCat => '고양이';

  @override
  String get typeRabbit => '토끼';

  @override
  String get typeHamster => '햄스터';

  @override
  String get typeBird => '새';

  @override
  String get typeOther => '기타';

  @override
  String get male => '수컷';

  @override
  String get female => '암컷';

  @override
  String get petDetail => '반려동물 정보';

  @override
  String get editPet => '반려동물 정보 수정';

  @override
  String deletePetTitle(Object name) {
    return '$name 정보를 삭제하시겠습니까?';
  }

  @override
  String get deletePetMessage =>
      '이 반려동물의 기록과 접종 예정도 삭제하고 알림을 지웁니다. 되돌릴 수 없습니다.';

  @override
  String get petDeleted => '반려동물을 삭제했습니다.';

  @override
  String get name => '이름';

  @override
  String get petType => '종류';

  @override
  String get breed => '품종';

  @override
  String get birthDate => '생년월일';

  @override
  String get age => '나이';

  @override
  String get gender => '성별';

  @override
  String get weight => '체중';

  @override
  String get neutering => '중성화 수술';

  @override
  String get done => '완료';

  @override
  String get notDone => '안 함';

  @override
  String get microchip => '마이크로칩 번호';

  @override
  String get deleting => '삭제 중…';

  @override
  String get deletePet => '이 반려동물 삭제';

  @override
  String get vaccinationsFetchFailed => '백신 접종 예정을 가져오지 못했습니다.';

  @override
  String get noUpcoming => '예정이 없습니다.';

  @override
  String upcomingLine(Object vaccine, Object date, Object due) {
    return '$vaccine: $date($due)';
  }

  @override
  String get unsupportedValue =>
      '등록된 값은 이 앱에서 지원하지 않습니다. 다시 선택하지 않으면 그대로 저장합니다.';

  @override
  String get petRegistered => '반려동물을 등록했습니다.';

  @override
  String get saved => '저장했습니다.';

  @override
  String get petNewTitle => '반려동물 등록';

  @override
  String get petEditTitle => '반려동물 수정';

  @override
  String get nameRequiredLabel => '이름(필수)';

  @override
  String get nameRequired => '이름을 입력해 주세요.';

  @override
  String get nameTooLong => '이름은 50자 이내로 입력해 주세요.';

  @override
  String get breedTooLong => '품종은 100자 이내로 입력해 주세요.';

  @override
  String get clearBirthDate => '생년월일 지우기';

  @override
  String get petWeightInvalid => '체중은 정수 3자리, 소수점 이하 2자리까지의 0 이상 숫자로 입력해 주세요.';

  @override
  String get neutered => '중성화 수술 완료';

  @override
  String get microchipTooLong => '마이크로칩 번호는 15자 이내로 입력해 주세요.';

  @override
  String get register => '등록하기';

  @override
  String get saveAction => '저장하기';

  @override
  String ageMonths(Object months) {
    return '$months개월';
  }

  @override
  String ageYears(Object years) {
    return '$years세';
  }

  @override
  String ageYearsMonths(Object years, Object months) {
    return '$years세 $months개월';
  }

  @override
  String get noPets => '등록된 반려동물이 없습니다.';

  @override
  String get breedUnregistered => '품종 미등록';

  @override
  String get statusScheduled => '예정';

  @override
  String get statusCompleted => '완료';

  @override
  String get statusCancelled => '중지';

  @override
  String get completedPickerHelp => '접종일 선택';

  @override
  String get completeVaccination => '접종 완료';

  @override
  String get completedDone => '접종 완료를 등록했습니다.';

  @override
  String get reschedulePickerHelp => '새 접종 예정일 선택';

  @override
  String get reschedule => '다시 등록';

  @override
  String get rescheduled => '예정을 다시 등록했습니다.';

  @override
  String get cancelScheduleTitle => '접종 예정을 중지하시겠습니까?';

  @override
  String cancelScheduleMessage(Object name) {
    return '‘$name’ 접종 예정을 중지합니다.';
  }

  @override
  String get cancelScheduleOk => '중지하기';

  @override
  String get scheduleCancelled => '접종 예정을 중지했습니다.';

  @override
  String get deleteScheduleTitle => '접종 예정을 삭제하시겠습니까?';

  @override
  String deleteScheduleMessage(Object name) {
    return '‘$name’ 접종 예정과 알림을 삭제합니다. 되돌릴 수 없습니다.';
  }

  @override
  String get scheduleDeleted => '접종 예정을 삭제했습니다.';

  @override
  String get addSchedule => '예정 추가';

  @override
  String get noSchedules => '아직 백신 접종 예정이 없습니다.\n‘예정 추가’에서 등록할 수 있습니다.';

  @override
  String get reminderInfo => '접종 예정일이 7일 이내가 되면 오전 9시에 한 번만 알림을 보내 드립니다.';

  @override
  String completedOn(Object date) {
    return '접종일 $date';
  }

  @override
  String completeSemantics(Object name) {
    return '$name 접종 완료';
  }

  @override
  String get cancelAction => '중지';

  @override
  String cancelSemantics(Object name) {
    return '$name 접종 중지';
  }

  @override
  String rescheduleSemantics(Object name) {
    return '$name 다시 등록';
  }

  @override
  String deleteSemantics(Object name) {
    return '$name 삭제';
  }

  @override
  String get addScheduleTitle => '백신 접종 예정 추가';

  @override
  String get registerAction => '등록';

  @override
  String get scheduleRegistered => '접종 예정을 등록했습니다.';

  @override
  String get vaccineName => '백신 이름';

  @override
  String get vaccineNameHint => '예: 종합 백신, 광견병';

  @override
  String get vaccineNameRequired => '백신 이름을 입력해 주세요.';

  @override
  String get vaccineNameTooLong => '백신 이름은 100자 이내로 입력해 주세요.';

  @override
  String get scheduleDate => '접종 예정일';
}
