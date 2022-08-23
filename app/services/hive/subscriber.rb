module Hive
  class Subscriber
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    # ignore miser accounts, only focus on FBO and whats open most recently
    def account
      @account ||= user.accounts.fbo.open.order(:created_at).last
    end

    def update_params(segments = ['all'])
      upsert_params = user_segment
      if segments.include?('all')
        upsert_params.merge!(
          balance_segment,
          funding_segment,
          application_segment,
          referral_segment
        )
      else
        upsert_params.merge!(balance_segment) if segments.include?('balance')
        upsert_params.merge!(funding_segment) if segments.include?('funding')
        if segments.include?('application')
          upsert_params.merge!(application_segment)
        end
        upsert_params.merge!(referral_segment) if segments.include?('referral')
      end
      upsert_params
    end

    def process(segments: ['all'])
      Hive::Client.new.upsert(
        email: user.email,
        data: update_params(segments).reject { |k, v| v.nil? }
      )
      return true
    rescue Faraday::ConnectionFailed
      return false
    end

    def user_segment
      {
        user_id: user.pfm_user.id,
        first_name: user.first_name,
        relationship_type: user.relationships.active.first&.status,
        partner_first_name: user.partner&.first_name,
        source: 'jc',
        jc_up_sub: true,
        jc_team: account&.team&.name
      }
    end

    def balance_segment
      account_status =
        if user.accounts.open.present?
          'open'
        elsif user.accounts.empty?
          'none'
        else
          'closed'
        end

      unless account
        return(
          {
            jc_account_status: account_status,
            jc_funded_last_month: false,
            jc_current_balance_in_cents: nil,
            jc_available_to_spend_in_cents: nil
          }
        )
      end
      if account.closed?
        return(
          {
            jc_funded_last_month: false,
            jc_current_balance_in_cents: 0,
            jc_available_to_spend_in_cents: 0,
            jc_account_status: 'closed'
          }
        )
      end

      {
        jc_funded_last_month:
          account
            .balance_snapshots
            .where(created_at: 30.days.ago.beginning_of_day..Time.current)
            .where('current_balance > 0')
            .exists?,
        jc_current_balance_in_cents: account.balances.total_current_balance,
        jc_available_to_spend_in_cents:
          account.balances.available_checking_balance,
        jc_account_status: account_status
      }
    end

    def funding_segment
      {
        jc_transfer_initiated:
          Transfer
            .where(account: user.accounts, limit_type: 'ach_debit')
            .first
            &.created_at
            &.to_date
            &.iso8601,
        jc_first_credited:
          user
            .accounts
            .map(&:initially_funded_at)
            .compact
            .sort
            .first
            &.to_date
            &.iso8601,
        jc_physical_cards_issued_on:
          user
            .accounts
            .where.not(cards_issued_at: nil)
            .minimum(:cards_issued_at)
            &.to_date
            &.iso8601
      }
    end

    def application_segment
      derived_approval =
        if user.account_applications.where(status: 'approved').present?
          'approved'
        elsif user.account_applications.where(status: 'rejected').present?
          'rejected'
        else
          'manual_review'
        end

      {
        jc_account_opened:
          user.accounts.order(:created_at).first&.created_at&.to_date&.iso8601,
        jc_app_started:
          (user.partners.map(&:created_at) + [user.created_at])
            .sort
            .first
            .to_date
            &.iso8601,
        jc_app_submitted: user.account_applications.first&.created_at,
        jc_approval_status: derived_approval
      }
    end

    def referral_segment
      {
        jc_referral_impressions_count: user.referral_logs.count,
        jc_referral_impressions_quarter_count:
          user.referral_logs.where(created_at: 90.days.ago..Time.current).count,
        jc_referral_full_conversions_count:
          user.referral_logs.fully_converted.count,
        jc_referral_last_full_conversion_on:
          user
            .referral_logs
            .fully_converted
            .last
            &.converted_full_at
            &.to_date
            &.iso8601,
        jc_referral_link: user.referral_share_link
      }
    end
  end
end
