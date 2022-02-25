module Users
  class HiveSubscribeJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:, segments: ['all'])
      user = User.find_by(id: id)
      Hive::Subscriber.new(user: user).process(segments: segments) if user
    end
  end
end
