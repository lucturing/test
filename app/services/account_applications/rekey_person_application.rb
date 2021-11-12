module AccountApplications
  class RekeyPersonApplication
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def process(field:, value:)
      if field == :ssn
        token_id = TokenId::Ssn.tokenize(value).id
        user.profile.update(ssn_token: token_id, ssn_last_4: value.to_s.last(4))
        if user.fbo_pending_migration&.ssn_token
          user.fbo_pending_migration.update(
            ssn_token: token_id,
            ssn_last_4: value.to_s.last(4)
          )
        end
      elsif field == :dob
        user.profile.update(date_of_birth: value)
        if user.fbo_pending_migration&.date_of_birth
          user.fbo_pending_migration.update(date_of_birth: value)
        end
      else
        raise Exception.new("#{field} is not a valid field to resubmit")
      end

      pa =
        user.person_applications.create(
          bank_client: Bank.default_bank.bank_client
        )
      PersonApplications::Submitter.new(person_application: pa).process

      pa.reload
    end
  end
end
