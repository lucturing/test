module Mailchimp
  class AppReviewRequester
    APP_REVIEW_JOURNEY_NAME = 'app_review_request'

    attr_reader :user, :app_review_request

    def initialize(user:)
      @user = user
      @app_review_request = user.app_review_requests.first
    end

    def process
      return unless app_review_request.present?
      return unless has_open_account?
      return if has_locked_accounts?

      modality = assign_modality
      app_review_request.update(modality: modality) if modality.present?

      Mailchimp::Journeys.new(user: user, journey_name: APP_REVIEW_JOURNEY_NAME)
        .process

      app_review_request.update(processed_at: Time.current)
    end

    private

    def has_locked_accounts?
      locked_accounts = user.accounts.where.not(zeta_locked_at: nil)
      unless locked_accounts.empty?
        app_review_request.update(
          processed_at: Time.current,
          processing_errors: 'user has one or more locked accounts'
        )
        true
      else
        false
      end
    end

    def has_open_account?
      open_account = user.accounts.find_by(status: 'open')
      unless open_account.present?
        app_review_request.update(
          processed_at: Time.current,
          processing_errors: 'user has no open accounts'
        )
        false
      else
        true
      end
    end

    def assign_modality
      unless user.device_tokens.empty?
        user
          .device_tokens
          .where.not(platform: nil)
          .order(:created_at)
          .last
          .platform
      else
        user
          .analytics_events
          .where(source: %w[android ios])
          .order(id: :desc)
          .last
          &.source
      end
    end
  end
end
