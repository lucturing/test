module Activity
  module Users
    class Created < Activity::Base
      def process
        user.create_profile unless user.profile
      end

      def process_async
        process # no need for async
      end
    end
  end
end
