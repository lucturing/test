module Treasury
  class Ach < Base
    RESOURCE = '/ach'
    TIME_WINDOW = '12:45:00 PST'
    ALLOWED_DAYS = [1, 2, 3, 4, 5]

    # sameday ACH cutoff is 8:30a PST / 3:30 UTC
    # standard ACH cutoff is 12:45p PST / 7:45p UTC
    def self.next_standard_time
      pst_time = Time.now.utc.in_time_zone('Pacific Time (US & Canada)')
      base = Time.parse("#{pst_time.strftime('%Y-%m-%d')} #{TIME_WINDOW}")
      t = pst_time >= base ? base + 1.day : base
      while !t.wday.in?(ALLOWED_DAYS) ||
              ::Holidays.on(t, %i[us observed]).present?
        t += 1.day
      end
      t
    end

    def create(params)
      client.post(resource: RESOURCE, data: params)
    end

    def retrieve(id:)
      client.get(resource: "#{RESOURCE}/#{id}").data
    end

    def update(id:)
      data = retrieve(id: id)
      t = Transfer.find_by(tp_id: id)
      t.update(effective_date: data.effective_date, status: data.status)
    end

    def cancel(id:)
      client.post(
        resource: "#{RESOURCE}/#{id}",
        data: { status: Transfer::CANCELED_STATUS }
      )
    end
  end
end
