module Kyc
  class Upserter
    attr_reader :from, :to

    def initialize(from:, to: Time.current)
      @from = from
      @to = to
    end

    def process
      kyc_data.map { |kd| upsert(kd) }
    end

    def kyc_data
      @kyc_data ||=
        Vault::Client
          .new(context: Vault::Client::TP_FBO_KEY)
          .kyc_api
          .all(from: from, to: to)
    end

    def upsert(kd)
      kd
    end
  end
end
