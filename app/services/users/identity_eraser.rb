module Users
  class IdentityEraser
    class EmailEraser
      attr_reader :object, :old_email, :new_email
      def initialize(object)
        @object = object
        @old_email = object.email
        @new_email = "archived+#{SecureRandom.uuid}@askzeta.com"
      end

      def process
        object.update!(email: new_email)
        if object.respond_to?(:identity_id)
          Heimdall::User.update(
            id: object.identity_id,
            data: {
              email: new_email
            }
          )
        end
      end
    end

    class PhoneNumberEraser
      attr_reader :object, :old_phone_number, :new_phone_number
      def initialize(object)
        @object = object
        @old_phone_number = object.phone_number
        @new_phone_number = '5555555555'
      end

      def process
        object.update!(phone_number: new_phone_number)
        if object.respond_to?(:identity_id)
          Heimdall::User.update(
            id: object.identity_id,
            data: {
              phone_number: new_phone_number
            }
          )
        end
      end
    end

    attr_reader :admin, :email, :phone_number, :errors, :erased, :user

    def initialize(
      admin: Admin.system_account,
      email: nil,
      phone_number: nil,
      user: nil
    )
      @admin = admin
      @email = email&.strip
      @phone_number = phone_number&.strip
      @user = user
      @errors = []
      @erased = []
    end

    def process
      if user.present?
        if user.accounts.open.exists?
          @errors <<
            "Could not expunge data for user ##{user.id} with an open account."
          return false
        end

        expunge_data_from(user)
        expunge_invitation_data
        user.profile.release_ssn
      else
        expunge_user_data
        expunge_invitation_data
      end

      if errors.present?
        ErrorLog.create(
          message: 'Failed to expunge user/invitation data',
          location: "#{self.class.name}#process",
          data: {
            errors: errors
          }
        )
        return false
      end
      true
    end

    private

    def expunge_data_from(object)
      # Only erase matching fields
      email_eraser = object.email == email ? EmailEraser.new(object) : nil
      email_eraser&.process

      phone_number_eraser =
        if object.phone_number == phone_number
          PhoneNumberEraser.new(object)
        else
          nil
        end
      phone_number_eraser&.process
      source = object.respond_to?(:user) ? object.user : object
      SystemLog.create(
        creator: admin,
        context: 'admin_action',
        event: 'admin_expunge_data',
        object: source,
        message: "Expunged #{source.class.name} data",
        data: {
          old_email: email_eraser&.old_email,
          new_email: email_eraser&.new_email,
          old_phone_number: phone_number_eraser&.old_phone_number,
          new_phone_number: phone_number_eraser&.new_phone_number
        }.compact
      )
      erased << source
    rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid => e
      @errors <<
        "Could not expunge data for #{object.class.name} ##{object.id} - #{e}"
    end

    def expunge_user_data
      # do not wipe both email and phone if only one is provided
      @expunge_user_data ||=
        matching_users.all? do |u|
          if u.accounts.open.exists?
            @errors <<
              "Could not expunge data for user ##{u.id} with an open account."
            false
          else
            expunge_data_from(u)
          end
        end
    end

    def expunge_invitation_data
      @expunge_invitation_data ||=
        matching_invitations.all? { |i| expunge_data_from(i) }
    end

    def matching_users
      @matching_users ||=
        User.where(email: email).or(User.where(phone_number: phone_number))
    end

    def matching_invitations
      @invitations ||=
        Invitation
          .where(email: email)
          .or(Invitation.where(phone_number: phone_number))
    end
  end
end
