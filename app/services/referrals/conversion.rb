module Referrals
  class Conversion
    attr_reader :user, :token, :account
    def initialize(user:, token: nil, account: nil)
      @user = user
      @token = token
      @account = account
    end

    def record
      return if user.blank? || unclaimed_log.blank?

      # These records should get expired daily, but just in case:
      return if unclaimed_log.impression_expired?

      unclaimed_log.update(referred_user: user)
    end

    def convert
      return if user.blank? || existing_referral_log.blank?

      # These records should get expired daily, but just in case:
      return if existing_referral_log.impression_expired?

      if account.blank?
        log_blank_account_conversion
        return
      end

      RedisMutex.with_lock("#{self.class.name}.convert.#{account.id}") do
        if existing_referral_log.converted_at.blank?
          existing_referral_log.update(
            referred_account: account,
            converted_at: Time.current
          )
          if existing_referral_log.referral_offer.conversion_trigger ==
               'account_approved'
            account.update(
              qualified_for_referral_full_conversion_at: Time.current
            )
          end

          ::Fraud::Referrals::LinkAnalyzer.new(
            existing_referral_log.referral_link
          ).process

          update_parent_link_consumption_count

          if existing_referral_log.referral_link&.owner&.is_a?(User)
            AnalyticsEvent.create(
              user: existing_referral_log.referral_link&.owner,
              name: 'referral-interaction',
              data: {
                interaction: 'user-converted',
                referralLinkId: existing_referral_log.referral_link.id
              }
            )
          end
        end
      ensure
        invalidate_other_logs(except: existing_referral_log) if user.present?
      end
    end

    def convert_full
      return if user.blank? || existing_referral_log.blank?
      return unless existing_referral_log.referral_link&.owner&.is_a?(User)

      # These records should get expired daily, but just in case:
      return if existing_referral_log.conversion_expired?

      if existing_referral_log.converted_full_at.blank?
        existing_referral_log.update(
          converted_full_at: Time.current,
          process_on: Date.current + 1.week
        )

        ::Fraud::Referrals::LinkAnalyzer.new(
          existing_referral_log.referral_link
        ).process

        AnalyticsEvent.create(
          user: existing_referral_log.referral_link.owner,
          name: 'referral-interaction',
          data: {
            interaction: 'account-converted',
            referralLinkId: existing_referral_log.referral_link.id
          }
        )
        return if existing_referral_log.referral_offer.payout_trigger == 'none'

        if existing_referral_log.referral_offer.referrer_payout_in_cents > 0
          ActivityEvent.create(
            event: Activity::Referrals::ReferrerConvertedFull::EVENT,
            user: existing_referral_log.referral_link.owner,
            meta: {
              id: existing_referral_log.id
            }
          )
        end

        if existing_referral_log.referral_offer.referred_payout_in_cents > 0
          ActivityEvent.create(
            event: Activity::Referrals::ReferredConvertedFull::EVENT,
            user: existing_referral_log.referred_user,
            meta: {
              id: existing_referral_log.id
            }
          )
        end
      end
    end

    private

    def unclaimed_log
      @unclaimed_log ||=
        ReferralLog.not_expired.impressions.valid.find_by(token: token)
    end

    def existing_referral_log
      @existing_referral_log ||=
        ReferralLog.for_referred(user_ids: [user.id]).valid.not_expired.first
    end

    def log_blank_account_conversion
      ErrorLog.create(
        location: "#{self.class}#convert",
        message:
          "Conversion requested for ReferralLog ##{existing_referral_log.id}, but provided blank account",
        data: {
          token: token,
          referred_user_id: user.id
        },
        source: existing_referral_log
      )
    end

    def invalidate_other_logs(except:)
      ReferralLog
        .for_referred(user_ids: account&.user_ids)
        .where.not(id: except&.id)
        .map do |log|
          log.invalidate(
            reason: "Invalidated on conversion of Account ##{account.id}"
          )
        end
    end

    def update_parent_link_consumption_count
      return unless existing_link.max_conversion_count.present?

      if parent_link_conversion_count >= existing_link.max_conversion_count
        existing_link.update(consumed_at: Time.current)
      end
    end

    def parent_link_conversion_count
      existing_link.referral_logs.converted.count
    end

    def existing_link
      existing_referral_log.referral_link
    end
  end
end
