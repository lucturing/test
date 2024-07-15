module Canary
  module Domains
    class Companions < Base
      def find_object
        Companion.find_by(id: args.id)
      end

      def new_adult_checker
        Monitors::Companions::NewAdultChecker.new.process
      end
    end
  end
end
