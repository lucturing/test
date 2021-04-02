module Users
  class HiveSubscribeJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      user = User.find_by(id: id)
      raise SafeJobRetryError unless user
      Hive::Subscriber.new(user: user).process
    end
  end
end
