module Companions
  class Submitter
    attr_reader :companion, :person_application, :account_application, :errors

    def initialize(companion:)
      @companion = companion
      @errors = []
    end
  end
end
