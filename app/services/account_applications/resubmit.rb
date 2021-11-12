module AccountApplications
  class Resubmit
    attr_reader :original_application, :new_user_app, :new_partner_app

    def initialize(original_application:, new_user_app:, new_partner_app:)
      @original_application = original_application
      @new_user_app = new_user_app
      @new_partner_app = new_partner_app
    end

    def process
      if original_application.account.present?
        raise Exception.new(
                'Account app cannot be resubmitted - has an account'
              )
      end
      user_ids = original_application.user_ids.map(&:to_i)
      unless user_ids.include?(new_user_app.user_id) &&
               user_ids.include?(new_partner_app.user_id)
        raise Exception.new(
                'Account app cannot be resubmitted - user mismatches'
              )
      end

      original_application.archive(by: Admin.system_account)

      submitter =
        AccountApplications::Submitter.new(
          user_application: new_user_app,
          partner_application: new_partner_app,
          override_ikey: true
        )

      submitter.process
      submitter.account_application
    end
  end
end
