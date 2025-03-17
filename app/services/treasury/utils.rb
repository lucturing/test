module Treasury
  class Utils
    ACH_TIME_WINDOW = '12:45:00 Pacific Time (US & Canada)'
    ACH_ALLOWED_DAYS = [1, 2, 3, 4, 5]

    REJECTED_STATUS = 'rejected'
    APPROVED_STATUS = 'approved'
    MANUAL_REVIEW = 'manual_review'
    DELAYED_STATUS = 'delayed'
    PROCESSING_STATUS = 'processing'

    ZETA_LOGO_FILE_ID = ENV['SERVER_ENV'] == 'production' ? 'file_11kwkp9f4bamqyf' : 'file_11kwkxfv16rymh7'

    # sameday ACH cutoff is 8:30a PST / 3:30 UTC
    # standard ACH cutoff is 12:45p PST / 7:45p UTC
    def self.next_standard_time
      pst_time = Time.now.utc.in_time_zone('Pacific Time (US & Canada)')
      base =
        DateTime.parse("#{pst_time.strftime('%Y-%m-%d')} #{ACH_TIME_WINDOW}")
      t = pst_time >= base ? base + 1.day : base
      while !t.wday.in?(ACH_ALLOWED_DAYS) ||
            ::Holidays.on(t, %i[us observed]).present?
        t += 1.day
      end
      t
    end
  end
end
