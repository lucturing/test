module Users
  class OnboardingStatusDeriver
    attr_reader :user, :status

    delegate :relationships,
             :user_type,
             :person_applications,
             :account_applications,
             :accounts,
             to: :user

    def initialize(user:)
      @user = user
      derive
    end

    def primary?
      user_type == 'primary'
    end

    def derive
      if account_applications.not_archived.empty?
        handle_no_account_apps
      else
        handle_account_apps
      end
    end

    def handle_no_account_apps
      if person_applications.empty?
        if primary?
          @status = 'primary_onboarding_incomplete'
        else
          @status = 'partner_onboarding_incomplete'
        end
      else
        handle_person_applications
      end
    end

    def handle_person_applications
      first_rel = relationships.active.first
      first_partner =
        if first_rel
          User.where(id: first_rel.users.map(&:id).map(&:to_i) - [user.id])
            .first
        else
          nil
        end
      if first_partner
        if first_partner.person_applications.present?
          if primary?
            @status = 'primary_onboarding_submit'
          else
            @status = 'partner_onboarding_submit'
          end
        else
          if first_partner.onboarding_status.to_s.include?('pass-device')
            @status = 'pass_phone_interrupted'
          else
            @status = 'awaiting_partner_completion'
          end
        end
      else
        if user.invitations.present?
          @status = 'primary_invite_sent'
        else
          @status = 'primary_no_invite_sent'
        end
      end
    end

    def handle_account_apps
      first_app = account_applications.not_archived.order(:created_at).first
      if first_app.status == 'rejected'
        @status = 'application_rejected'
      elsif first_app.status == 'approved'
        @status = 'application_approved'
      else
        @status = 'application_pending'
      end
    end
  end
end
