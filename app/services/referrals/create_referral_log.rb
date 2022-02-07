module Referrals
  class CreateReferralLog
    def initialize(link:, user_agent: nil, ip_address: nil)
      @link = link
      @user_agent = user_agent
      @ip_address = ip_address
    end

    def process
      ReferralLog
        .create(
          referral_link: link,
          ip_address: ip_address,
          user_agent: user_agent,
          os: os,
          token: generate_token
        )
        .tap do |log|
          ::Fraud::Referrals::LinkAnalyzer.new(link).process if log.persisted?
        end
    end

    private

    attr_reader :link, :user_agent, :ip_address

    def generate_token
      SecureRandom.uuid
    end

    def os
      Browser.new(user_agent, accept_language: 'en-us').platform.name
    end
  end
end
