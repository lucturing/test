module Canary
  module Domains
    class AccountApplications < Base
      def submission_checker
        obj = AccountApplication.find_by(id: @args.id)
        Monitors::AccountApplications::SubmissionChecker.new(
          account_application: obj
        ).process
      end

      def enrollment_checker
        Monitors::AccountApplications::OfacEnrollmentChecker.new.process
      end
    end
  end
end
