module Hive
  class Subscriber
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def process
      Hive::Client.new.upsert(email: user.email, data: upsert_params)
    end

    def upsert_params
      {
        user_id: user.pfm_user.id,
        first_name: user.first_name,
        last_name: user.last_name,
        relationship_type: user.relationships.active.last&.status,
        partner_first_name: user.partner&.first_name,
        partner_last_name: user.partner&.last_name,
        source: 'jc',
        jc_up_sub: true
      }.reject { |k, v| v.nil? || v.empty? }
    end
  end
end
