module Users
  class AdminCelebratoryNotifJob < ActiveJob::Base
    queue_as :low

    def perform(count:)
      notif_msg =
        "The Zeta team is on 🔥! We just acquired #{
          count
        } couples today for Joint Card"
      SlackNotifier.send(notif_msg, user_activity: true)
    end
  end
end
