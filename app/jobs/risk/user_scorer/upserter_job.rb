module Risk
  module UserScorer
    class UpserterJob < ActiveJob::Base
      queue_as :low

      def perform(id:)
        user = User.find_by(id: id)
        return unless user
        Upserter.new(user: user).process
      end
    end
  end
end
