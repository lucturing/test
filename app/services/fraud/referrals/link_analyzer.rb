module Fraud
  module Referrals
    class LinkAnalyzer
      DAILY_IMPRESSION_LIMIT = 10
      DAILY_IMPRESSION_WINDOW_HRS = 24
      CONVERSION_LIMIT = 3
      attr_reader :risk_factors

      def initialize(link, eval_time: Time.current)
        @link = link
        @risk_factors = []
        @eval_time = eval_time
      end

      def process
        detect_fraud

        if high_risk?
          link.flag(
            level: :high_risk,
            reason: "Automatically flagged (#{risk_factors.to_sentence})"
          )
        elsif med_risk?
          link.flag(
            level: :medium_risk,
            reason: "Automatically flagged (#{risk_factors.to_sentence})"
          )
        else
          link.flag(level: :low_risk, reason: 'No risk factors detected')
        end
      end

      def high_risk?
        # TODO: Update once we know enough about fraud/abuse patterns to detect high risk
        false
      end

      def med_risk?
        risk_factors.present?
      end

      private

      attr_reader :link, :eval_time

      def detect_fraud
        return if link.snoozed?

        past_24hr_count =
          link.referral_logs.where(created_at: impression_window).count

        conversions_since_last_snooze =
          link.referral_logs.where(converted_at: conversion_window).count

        if past_24hr_count > DAILY_IMPRESSION_LIMIT
          risk_factors <<
            "Has had more than #{DAILY_IMPRESSION_LIMIT} impressions in the past #{DAILY_IMPRESSION_WINDOW_HRS} hours"
        end

        if conversions_since_last_snooze > CONVERSION_LIMIT
          risk_factors <<
            "Has had more than #{CONVERSION_LIMIT} conversions since #{last_snooze}"
        end
      end

      def impression_window
        @impression_window ||=
          (eval_time - DAILY_IMPRESSION_WINDOW_HRS.hours)..eval_time
      end

      def conversion_window
        @conversion_window ||= last_snooze..eval_time
      end

      def last_snooze
        @last_snooze ||= link.last_snoozed_at || link.created_at
      end
    end
  end
end
