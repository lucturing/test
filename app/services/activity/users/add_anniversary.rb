module Activity
  module Users
    class AddAnniversary < Activity::Base
      EVENT = 'add_anniversary'

      def process
        Alert.create(
          user: user,
          title: "When's your anniversary?",
          subtitle: "Tell us your love story and we'll share the love.",
          event: EVENT,
          expires_at: 15.days.from_now
        )
      end

      def process_async
        process
      end
    end
  end
end
