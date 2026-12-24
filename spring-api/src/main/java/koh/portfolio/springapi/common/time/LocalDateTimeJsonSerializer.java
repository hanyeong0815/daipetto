package koh.portfolio.springapi.common.time;

import org.springframework.boot.jackson.JacksonComponent;
import tools.jackson.core.JsonGenerator;
import tools.jackson.databind.SerializationContext;
import tools.jackson.databind.ValueSerializer;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;

// 応答の日時はJSTのオフセット付きで返す（例: 2026-05-17T10:00:00+09:00、07_API_Design §2-7）。
// DBとドメインはJSTの LocalDateTime のまま扱い、JSONに出す時だけオフセットを付ける
@JacksonComponent
public class LocalDateTimeJsonSerializer extends ValueSerializer<LocalDateTime> {

    @Override
    public void serialize(LocalDateTime value, JsonGenerator gen, SerializationContext context) {
        gen.writeString(value.truncatedTo(ChronoUnit.SECONDS)
                .atZone(ServerTime.ZONE_ID)
                .format(DateTimeFormatter.ISO_OFFSET_DATE_TIME));
    }
}
