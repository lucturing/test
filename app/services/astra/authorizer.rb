module Astra
  class Authorizer
    include Astra::Vaultable
    include Astra::Authorizable

    REFRESH_EXPIRY_DAYS = 10

    attr_reader :user, :errors

    delegate :astra_access_token,
             :astra_refresh_token,
             :astra_access_token_expires_at,
             :astra_refresh_token_expires_at,
             to: :user

    def initialize(user:)
      @user = user
      @errors = []
    end

    def authorize
      # If user has an astra_access_token and astra_access_token_expires_at
      # is in the future, then the user is already authorized. Refresh
      # the token if it's expired.
      if astra_access_token &&
         astra_access_token_expires_at.after?(Time.current)
        return true
      end

      # OTHERWISE,
      # Create user intent ID or use existing
      if user.astra_user_intent_id.blank?
        intent_creator = Astra::UserIntents::Creator.new(user:)
        intent_creator.process
        if intent_creator.errors.present?
          ErrorLog.create(
            source: user,
            location: "#{self.class}#authorize",
            message: intent_creator.errors.first[:message],
            data: intent_creator.errors
          )
          @errors += intent_creator.errors
          return false
        end

        # Make sure Astra user intent ID is present at least
        if user.reload.astra_user_intent_id.blank?
          @errors << {
            code: 'user_intent_not_present',
            message: 'User has not registered intent.'
          }
          return false
        end
      end

      # We can't authorize a user who hasnt been approved
      # or things break with Astra getting stuck in `pending`
      # on the user intent.
      checking_counter = 0

      while !user.reload.astra_intent_approved? && checking_counter < 6
        checking_counter += 1
        sleep(1)
        Astra::UserIntents::Updater.new(user:).process
      end

      unless user.reload.astra_intent_approved?
        @errors << {
          code: 'user_intent_not_approved',
          message: 'User intent has not been approved.'
        }
        ErrorLog.create(
          source: user,
          location: "#{self.class}#authorize",
          message: 'User intent has not been approved yet.'
        )
        return false
      end

      # Tokenizer will authorize the user via api using "Trusted Authentication"
      # This token is used to obtain an access token and refresh token
      tokenizer = Astra::Identity::Tokenizer.new(user:)
      tokenizer.process
      user.reload

      if tokenizer.errors.present?
        @errors += tokenizer.errors
        return false
      elsif astra_access_token.blank?
        @errors << { token: 'Failed to get access token' }
        return false
      end

      true
    end
  end
end
