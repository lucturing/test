module Users
  class Updater
    self::ValidationError = Class.new(StandardError)

    attr_reader :user,
                :seen_ftes,
                :relationship_status,
                :team_name,
                :timezone,
                :pending_partner_first_name,
                :pending_partner_last_name,
                :pending_partner_date_of_birth,
                :pending_relationship_status,
                :store_review_prompted,
                :preferences,
                :errors

    def initialize(
      user:,
      seen_ftes: nil,
      relationship_status: nil,
      team_name: nil,
      timezone: nil,
      pending_partner_first_name: nil,
      pending_partner_last_name: nil,
      pending_partner_date_of_birth: nil,
      pending_relationship_status: nil,
      store_review_prompted: nil,
      preferences: nil
    )
      @user = user
      @seen_ftes = seen_ftes
      @relationship_status = relationship_status
      @team_name = team_name
      @timezone = timezone
      @pending_partner_first_name =
        pending_partner_first_name&.strip&.remove_smart_quotes
      @pending_partner_last_name =
        pending_partner_last_name&.strip&.remove_smart_quotes
      @pending_relationship_status = pending_relationship_status
      @pending_partner_date_of_birth = pending_partner_date_of_birth
      @store_review_prompted = store_review_prompted
      @preferences = preferences
      @errors = []
    end

    def valid_params?
      validate_params!
      errors.blank?
    end

    def process
      return false unless valid_params?

      update_params =
        { preferences: json_preferences }.tap do |to_update|
          if seen_ftes.present?
            to_update[:seen_ftes] = user.seen_ftes | seen_ftes
          end
          to_update[:team_name] = team_name if team_name.present?
          if timezone.present? && ActiveSupport::TimeZone[timezone].present?
            to_update[:timezone] = timezone
          end
          if pending_partner_first_name.present?
            to_update[:pending_partner_first_name] = pending_partner_first_name
          end
          if pending_partner_last_name.present?
            to_update[:pending_partner_last_name] = pending_partner_last_name
          end
          if pending_partner_date_of_birth.present?
            to_update[:pending_partner_date_of_birth] =
              pending_partner_date_of_birth
          end

          if pending_relationship_status.present?
            to_update[:pending_relationship_status] =
              pending_relationship_status
          end

          unless store_review_prompted.nil?
            to_update[:store_review_prompted_at] = Time.current
          end
        end

      # TODO: Move to a team-level setting
      if relationship_status.present?
        user.relationships.last&.update(status: relationship_status)
      end

      if user.update(update_params)
        if json_preferences['goalsSort'].present?
          json_preferences['goalsSort'].map do |account_id, positions|
            positions.each_with_index do |goal_id, position|
              subaccount = user.subaccounts.find_by(id: goal_id)
              SubaccountUserPreference
                .find_or_initialize_by(
                  user_id: user.id,
                  subaccount_id: subaccount.id
                )
                .update(position: position)
            end
          end
        end
        return true
      else
        return false
      end
    end

    def validate_params!
      @validate_params ||=
        begin
          validate_name_fields
          validate_date_of_birth
        end
    end

    private

    def json_preferences
      @json_preferences ||=
        begin
          JSON.parse(preferences)
        rescue JSON::ParserError, TypeError
          user.preferences
        end
    end

    def validate_name_fields
      %i[
        pending_partner_first_name
        pending_partner_last_name
      ].each do |param_name|
        value = send(param_name)
        next unless value.present?
        name_validator = Users::NameValidator.new(value)

        if name_validator.invalid?
          name = param_name == :pending_partner_first_name ? 'first' : 'last'

          errors << {
            param_name =>
              "Sorry, your partner's #{name} name #{name_validator.error_message}."
          }
        end
      end
    end

    def validate_date_of_birth
      return if pending_partner_date_of_birth.blank?

      date = Date.parse(pending_partner_date_of_birth)
      if date.before?(122.years.ago)
        errors << {
          pending_partner_date_of_birth:
            'Did you know? The oldest known person on record lived 122 years.'
        }
      end

      # TODO: Need to account for companions/minors later on. Unlikely to need to do so
      # here as this is only used during current onboarding flow (Joint accounts only)
      if date.after?(18.years.ago)
        errors << {
          pending_partner_date_of_birth:
            'Your partner needs to be 18 years or older to open an account.'
        }
      end
    rescue Date::Error
      errors << {
        pending_partner_date_of_birth:
          "Your partner's date of birth must be a valid date."
      }
    end
  end
end
