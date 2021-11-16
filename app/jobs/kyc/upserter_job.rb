module Kyc
  class UpserterJob < ActiveJob::Base
    queue_as :low

    def perform(from: 1.day.ago.beginning_of_day.to_s)
      Kyc::Upserter.new(from: Time.parse(from)).process
    end
  end
end
