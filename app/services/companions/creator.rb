module Companions
  class Creator
    attr_reader :host,
                :account,
                :profile,
                :errors,
                :account_application,
                :identity_id

    delegate :first_name,
             :last_name,
             :email,
             :phone_number,
             :date_of_birth,
             :persona,
             :city,
             :state,
             :street_address_1,
             :street_address_2,
             :zipcode,
             :existing_avatar,
             to: :profile

    def initialize(host:, account:, profile:, identity_id:)
      @host = host
      @account = account
      @identity_id = identity_id
      @profile = OpenStruct.new(profile)
      @errors = []
    end

    def companion
      use_host_address = !street_address_1.present?

      @companion ||=
        Companion.new(
          first_name:,
          last_name:,
          email:,
          phone_number:,
          account_id: account.id,
          host_user_id: host.id,
          identity_id:,
          date_of_birth:,
          city: use_host_address ? host.profile.city : city,
          state: use_host_address ? host.profile.state : state,
          street_address_1:
            use_host_address ? host.profile.street_address_1 : street_address_1,
          street_address_2:
            use_host_address ? host.profile.street_address_2 : street_address_2,
          zipcode: use_host_address ? host.profile.zipcode : zipcode,
          mailing_city: host.profile.mailing_city,
          mailing_state: host.profile.mailing_state,
          mailing_street_address_1: host.profile.mailing_street_address_1,
          mailing_street_address_2: host.profile.mailing_street_address_2,
          mailing_zipcode: host.profile.mailing_zipcode
        )
    end

    def existing_user
      @existing_user = User.find_by(identity_id:)
    end

    def process
      %i[
        validate_profile_info
        validate_account
        validate_household_member
        validate_existing_user
      ].each do |meth|
        send(meth.to_sym)
        return false if errors.present?
      end

      unless companion.save
        companion.errors.each do |error|
          errors << { "#{error.attribute}" => error.full_message }
        end
        return false
      end

      if existing_user && existing_user.profile.avatar.present?
        Asset.create(
          cdn_short_url: existing_user.profile.avatar.cdn_short_url,
          format: existing_user.profile.avatar.format,
          key: existing_user.profile.avatar.key,
          parent: companion,
          creator: companion
        )
      elsif existing_avatar&.key.present?
        Asset.create(
          cdn_short_url: existing_avatar.cdn_short_url,
          format: existing_avatar.format,
          key: existing_avatar.key,
          parent: companion,
          creator: companion
        )
      end

      Invitation.create(
        account_id: account.id,
        sender: host,
        claimer: companion,
        email:,
        phone_number:,
        first_name:,
        last_name:,
        claim_started_at: Time.current,
        claimed_at: Time.current,
        full_claimed_at: Time.current,
        persona:,
        invitation_type: Invitation::COMPANION_TYPE,
        subtype: Invitation::COMPANION_TYPE,
        skip_client_update: true
      )

      if submitter.process
        @account_application = submitter.account_application
      else
        submitter.errors.each { |error| errors << error }
      end

      account_application && account_application.persisted?
    end

    def validate_existing_user
      return unless existing_user.present?

      if existing_user.accounts.select(&:involved_in_fraud?).any?
        errors << {
          email: 'Sorry, this person cannot be added as a companion.'
        }
      end

      if existing_user.person_applications.denied.any?

        errors << {
          email: 'Sorry, this person cannot be added as a companion.'
        }
      end

      if existing_user.profile.date_of_birth != companion.date_of_birth

        errors << {
          email: "Sorry, that doesnt match what we have on file for #{existing_user.email}."
        }
      end

      if existing_user.last_name.downcase.strip != companion.last_name.downcase.strip

        errors << {
          email: "Sorry, that doesnt match what we have on file for #{existing_user.email}."
        }
      end

      # matching is a good thing
      first_name_matches = Comparators::String.mostly_match?(
        companion.first_name.downcase.strip,
        existing_user.first_name.downcase.strip
      )
      legal_first_name_matches = Comparators::String.mostly_match?(
        companion.first_name.downcase.strip,
        existing_user.legal_first_name.downcase.strip
      )
      return if first_name_matches || legal_first_name_matches

      errors << {
        email: "Sorry, that doesnt match what we have on file for #{existing_user.email}."
      }
    end

    def validate_profile_info
      profile_validator =
        Companions::ProfileValidator.new(
          first_name: first_name.strip,
          last_name: last_name.strip,
          email: email.downcase.strip,
          phone_number: phone_number.strip,
          street_address_1: street_address_1.strip,
          street_address_2: street_address_2&.strip,
          city: city.strip,
          state: state.strip,
          zipcode: zipcode.strip,
          date_of_birth:,
          account:
        )
      @errors = profile_validator.errors if profile_validator.errors.present?
    end

    def submitter
      @submitter ||= Companions::Submitter.new(companion:)
    end

    def validate_identity
      # make sure the identity isnt already associated with this account.
      identity_set =
        (
          account.owners.map(&:identity_id) +
            account.companions.active.map(&:identity_id)
        ).uniq.compact

      return unless identity_set.include?(identity_id)

      errors << {
        email: 'Sorry, this email is already associated with this account.'
      }
    end

    def validate_account
      if account.closed?
        errors << { account_id: 'Sorry, this account is closed.' }
      end

      return unless account.close_requested_at.present?

      errors << { account_id: 'Sorry, this account is closing.' }
    end

    def validate_household_member
      validator =
        Invitations::MemberValidator.new(
          account:,
          identity_id:,
          is_companion: true
        )
      validator.validate

      return unless validator.errors.present?

      validator.errors.each { |error| errors << error }
    end
  end
end
