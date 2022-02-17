require 'MailchimpMarketing'

module Mailchimp
  class Journeys
    JOURNEY_MAP = {
      'welcome_pt_2_unfunded' => {
        id: 111,
        step: 1115,
        server: 'us15'
      },
      'welcome_pt_2_funded' => {
        id: 115,
        step: 1127,
        server: 'us15'
      },
      'welcome_pt_3_unfunded' => {
        id: 119,
        step: 1135,
        server: 'us15'
      },
      'welcome_pt_4_unfunded' => {
        id: 123,
        step: 1155,
        server: 'us15'
      },
      'welcome_pt_5_unfunded' => {
        id: 127,
        step: 1159,
        server: 'us15'
      },
      'welcome_pt_6_unfunded' => {
        id: 131,
        step: 1163,
        server: 'us15'
      },
      'welcome_pt_7_unfunded' => {
        id: 135,
        step: 1167,
        server: 'us15'
      },
      'welcome_pt_8_unfunded' => {
        id: 139,
        step: 1171,
        server: 'us15'
      },
      'anniversary' => {
        id: 159,
        step: 1207,
        server: 'us15'
      },
      'birthday' => {
        id: 163,
        step: 1215,
        server: 'us15'
      },
      'card_sent_reminder' => {
        id: 143,
        step: 1175,
        server: 'us15'
      },
      'card_usage_reminder' => {
        id: 147,
        step: 1183,
        server: 'us15'
      },
      'finish_application_reminder_pt_1' => {
        id: 151,
        step: 1191,
        server: 'us15'
      },
      'finish_application_reminder_pt_2' => {
        id: 155,
        step: 1199,
        server: 'us15'
      }
    }

    attr_reader :user, :journey_name

    def initialize(user:, journey_name:)
      @user = user
      @journey_name = journey_name
    end

    def journey_id
      JOURNEY_MAP.dig(journey_name.to_s, :id)
    end

    def step_id
      JOURNEY_MAP.dig(journey_name.to_s, :step)
    end

    def server
      JOURNEY_MAP.dig(journey_name.to_s, :server)
    end

    def process
      unless journey_id
        ErrorLog.create
        return
      end

      if ENV['MAILCHIMP_API_KEY'].present?
        client.customerJourneys.trigger(
          journey_id,
          step_id,
          { email_address: user.email }
        )
      else
        return true
      end
    end

    def client
      return @client if @client
      @client = MailchimpMarketing::Client.new
      @client.set_config({ api_key: ENV['MAILCHIMP_API_KEY'], server: server })
      @client
    end
  end
end
