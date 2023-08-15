module AccountApplications
  class Processor
    attr_reader :account_application

    def initialize(account_application:)
      @account_application = account_application
    end

    def process(async: true)
      if async
        if run_delayed
          AccountApplications::SubmitterJob
            .set(wait_until: 10.minutes.from_now)
            .perform_later(id: account_application.id)
        else
          AccountApplications::SubmitterJob.perform_later(
            id: account_application.id
          )
        end
        return
      end

      AccountApplications::Tp::Waterfall.new(
        account_application: account_application
      ).process
    end

    private

    def run_delayed
      ENV['SERVER_ENV'] != 'production' &&
        account_application
          .users
          .map(&:last_name)
          .map(&:downcase)
          .include?('delayed')
    end
  end
end
