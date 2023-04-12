module AccountApplications
  class Updater
    attr_reader :account_application

    def initialize(account_application:)
      @account_application = account_application
    end

    # for now, we just have the TP updater since TP is our only BaaS
    def process
      Updaters::Tp::Default.new(account_application: account_application)
        .process
    end
  end
end
