require 'MailchimpMarketing'

module Mailchimp
  class Journeys
    attr_reader :user, :journey_name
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
        id: nil,
        step: nil,
        server: nil
      },
      'welcome_pt_5_unfunded' => {
        id: nil,
        step: nil,
        server: nil
      },
      'welcome_pt_6_unfunded' => {
        id: nil,
        step: nil,
        server: nil
      },
      'welcome_pt_7_unfunded' => {
        id: nil,
        step: nil,
        server: nil
      },
      'welcome_pt_8_unfunded' => {
        id: nil,
        step: nil,
        server: nil
      },
      'anniversary' => {
        id: nil,
        step: nil,
        server: nil
      },
      'birthday' => {
        id: nil,
        step: nil,
        server: nil
      },
      'card_sent_reminder' => {
        id: nil,
        step: nil,
        server: nil
      },
      'card_usage_reminder' => {
        id: nil,
        step: nil,
        server: nil
      },
      'finish_application_reminder_pt_1' => {
        id: nil,
        step: nil,
        server: nil
      },
      'finish_application_reminder_pt_2' => {
        id: nil,
        step: nil,
        server: nil
      }
    }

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

      client.customerJourneys.trigger(
        journey_id,
        step_id,
        { email_address: user.email }
      )
    end

    def client
      return @client if @client
      @client = MailchimpMarketing::Client.new
      @client.set_config({ api_key: ENV['MAILCHIMP_API_KEY'], server: server })
      @client
    end
  end
end
