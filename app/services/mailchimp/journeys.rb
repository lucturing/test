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
      },
      'finish_application_reminder_pt_3' => {
        id: 175,
        step: 1319,
        server: 'us15'
      },
      'finish_application_reminder_pt_4' => {
        id: 183,
        step: 1331,
        server: 'us15'
      },
      'finish_application_reminder_pt_5' => {
        id: 187,
        step: 1343,
        server: 'us15'
      },
      'finish_application_reminder_pt_6' => {
        id: 191,
        step: 1355,
        server: 'us15'
      },
      'finish_application_reminder_pt_7' => {
        id: 195,
        step: 1367,
        server: 'us15'
      },
      'finish_application_reminder_pt_8' => {
        id: 199,
        step: 1379,
        server: 'us15'
      },
      'manual_review_reminder_self' => {
        id: 203,
        step: 1395,
        server: 'us15'
      },
      'manual_review_reminder_partner' => {
        id: 207,
        step: 1407,
        server: 'us15'
      },
      'direct_deposit_reminder_journey_pt1' => {
        id: 211,
        step: 1419,
        server: 'us15'
      },
      'direct_deposit_reminder_journey_pt2' => {
        id: 215,
        step: 1431,
        server: 'us15'
      },
      'direct_deposit_reminder_journey_pt3' => {
        id: 219,
        step: 1443,
        server: 'us15'
      },
      'direct_deposit_reminder_journey_pt4' => {
        id: 223,
        step: 1455,
        server: 'us15'
      },
      'application_not_yet_submitted_45days_vip_reminder' => {
        id: 259,
        step: 1567,
        server: 'us15'
      },
      'app_review_request' => {
        id: 247,
        step: 1531,
        server: 'us15'
      },
      'tos_update_july_2023' => {
        id: 296,
        step: 1784,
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
    rescue MailchimpMarketing::ApiError
      return false
    end

    def client
      return @client if @client
      @client = MailchimpMarketing::Client.new
      @client.set_config({ api_key: ENV['MAILCHIMP_API_KEY'], server: server })
      @client
    end
  end
end
