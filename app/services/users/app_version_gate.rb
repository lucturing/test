module Users
  class AppVersionGate
    MOBILE_USER_EVENTS_REQUIRED_VERSION = '7.6.0'

    attr_reader :required_version, :user_version

    def initialize(required_version:, user_version:)
      @required_version = required_version&.gsub('.', '')&.to_i
      @user_version = user_version&.to_s&.gsub('.', '')&.to_i
    end

    def access_permitted?
      return false unless user_version.present? && required_version.present?
      user_version >= required_version
    end
  end
end
