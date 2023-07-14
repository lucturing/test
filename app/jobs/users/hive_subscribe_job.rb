module Users
  class HiveSubscribeJob < ActiveJob::Base
    queue_as :low

    def perform(id:, segments: ['all'])
      return true if ENV['SERVER_ENV'] == 'preprod'
      user = User.find_by(id: id)
      return unless user
      subscriber = Hive::Subscriber.new(user: user)
      processed = subscriber.process(segments: segments)

      unless processed
        Users::HiveSubscribeJob
          .set(wait_until: 1.minute.from_now)
          .perform_later(id: id, segments: segments)
      end
    end
  end
end
