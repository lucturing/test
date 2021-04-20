module Treasury
  class Ach < Base
    RESOURCE = '/ach'
    TIME_WINDOW = '12:45:00 Pacific Time (US & Canada)'
    ALLOWED_DAYS = [1, 2, 3, 4, 5]

    # sameday ACH cutoff is 8:30a PST / 3:30 UTC
    # standard ACH cutoff is 12:45p PST / 7:45p UTC
    def self.next_standard_time
      pst_time = Time.now.utc.in_time_zone('Pacific Time (US & Canada)')
      base = DateTime.parse("#{pst_time.strftime('%Y-%m-%d')} #{TIME_WINDOW}")
      t = pst_time >= base ? base + 1.day : base
      while !t.wday.in?(ALLOWED_DAYS) ||
              ::Holidays.on(t, %i[us observed]).present?
        t += 1.day
      end
      t
    end

    def create(params:, idempotency_key:)
      client.post(
        resource: RESOURCE, data: params, idempotency_key: idempotency_key
      )
    end

    def retrieve(id:)
      client.get(resource: "#{RESOURCE}/#{id}").data
    end

    def cancel(id:)
      client.patch(
        resource: "#{RESOURCE}/#{id}",
        data: { status: Transfer::CANCELED_STATUS }
      )
    end
  end
end
