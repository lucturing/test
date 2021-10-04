module FboMigration
  class OptIn
    attr_reader :errors

    def initialize(user, args)
      @user = user
      @args = OpenStruct.new(args)
      @errors = []
    end

    def process
      migration.save.tap do |success|
        if success
          carry_over_ssn_token_to_profile
          if account.users.any?(&:requires_fbo_opt_in)
            remind_partners_to_opt_in
          else
            send_confirmation_email
          end
        else
          errors << migration.errors.messages
        end
      end
    end

    private

    attr_reader :args, :user

    def account
      @account ||= user.accounts.miser.first
    end

    def migration
      @migration ||=
        FboPendingMigration
          .find_or_initialize_by(user: user, account: account)
          .tap do |record|
            record.assign_attributes(
              {
                ssn_token: args.ssn_token,
                ssn_last_4: args.ssn_last_4,
                date_of_birth: args.date_of_birth,
                city: args.city,
                state: args.state,
                street_address_1: args.street_address_1,
                street_address_2: args.street_address_2,
                zipcode: args.zipcode,
                mailing_city: args.mailing_city,
                mailing_state: args.mailing_state,
                mailing_street_address_1: args.mailing_street_address_1,
                mailing_street_address_2: args.mailing_street_address_2,
                mailing_zipcode: args.mailing_zipcode
              }.compact
            )
          end
    end

    def carry_over_ssn_token_to_profile
      if args.ssn_token.present? && user.profile.ssn_token.blank?
        user.profile.update(ssn_token: args.ssn_token)
      end
    end

    def remind_partners_to_opt_in
      return unless migration.saved_change_to_completed_at?

      account
        .users
        .where.not(id: user.id)
        .each do |partner|
          if partner.requires_fbo_opt_in
            Activity::ScheduleJob
              .set(wait: 1.week)
              .perform_later(
                event_name: Activity::Accounts::FboReminder::EVENT,
                user_id: partner.id,
                meta: {
                  id: account.id
                }
              )
          end
        end
    end

    def send_confirmation_email
      return unless migration.saved_change_to_completed_at?
      account.users.each do |user|
        FboOptInMailer.whats_next(user: user).deliver
      end
    end
  end
end
