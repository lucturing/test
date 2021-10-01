module Fraud
  class SanctionsUpserter
    DEFAULT_DAYS_AGO = 2

    attr_reader :from, :to

    def initialize(
      from: DEFAULT_DAYS_AGO.days.ago.beginning_of_day,
      to: Time.current
    )
      @from = from
      @to = to
    end

    def process
      return unless upstream_data.present?

      upstream_data.map { |data| upsert(data) }
    end

    def upsert(data)
      d = OpenStruct.new(data)
      user = User.find_by(id: d.userIdHash)

      return unless user

      %w[sanction pep adverseMedia].map do |type|
        set = OpenStruct.new(d[type])

        next unless set.level

        datum =
          ScreeningDatum.find_or_initialize_by(
            user_id: user.id,
            code: type,
            level: set.level
          )
        begin
          datum.update(reason_codes: set.reasonCodes)
        rescue ActiveRecord::RecordNotUnique
          datum =
            ScreeningDatum.find_by(
              user_id: user.id,
              code: type,
              level: set.level
            )
          datum.update(reason_codes: set.reasonCodes)
        end
      end
    end

    def upstream_data
      @upstream_data ||= sanctions_api.get(from: from, to: to)
    end

    def sanctions_api
      Vault::Client.new(context: nil).sardine_sanctions_api
    end
  end
end
