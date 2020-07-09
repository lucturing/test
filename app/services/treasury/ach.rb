module Treasury
  class Ach < Base
    RESOURCE = '/ach'

    # sameday ACH cutoff is 8:30a PST / 3:30 UTC
    # standard ACH cutoff is 12:45p PST / 7:45p UTC
    def self.next_standard_time
      pst_time = Time.now.utc.in_time_zone('Pacific Time (US & Canada)')
      base = Time.parse("#{pst_time.strftime('%Y-%m-%d')} 08:30:00 PST")
      t = pst_time >= base ? base + 1.day : base
      while !t.wday.in?([1, 2, 3, 4, 5]) ||
              Holidays.on(t, %i[us observed]).present?
        t += 1.day
      end
      t
    end

    def self.is_date_a_business_day?(d)
      return false unless d.wday.in?([1, 2, 3, 4, 5])
    end

    def create(params)
      response = client.post(resource: RESOURCE, data: params)
    end
  end
end
