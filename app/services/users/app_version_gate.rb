module Users
  class AppVersionGate
    MOBILE_USER_EVENTS_REQUIRED_VERSION = '7.6.0'.freeze
    PAYCHECKS_ON_BILL_CALENDAR_REQUIRED_VERSION = '8.2.0'.freeze

    attr_reader :required_version, :user_version, :max_version

    def initialize(required_version:, user_version:, max_version: nil)
      @required_version = required_version&.gsub('.', '')&.to_i
      @user_version = user_version&.to_s&.gsub('.', '')&.to_i
      @max_version = max_version&.to_s&.gsub('.', '')&.to_i
    end

    def access_permitted?
      return false unless user_version.present? && required_version.present?
      return false if max_version.present? && user_version > max_version

      user_version >= required_version
    end
  end
end
