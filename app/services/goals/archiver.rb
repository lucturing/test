module Goals
  class Archiver
    attr_reader :goal, :user, :xfer, :skip_notifications, :archive_type

    def initialize(
      goal:,
      user:,
      skip_notifications: false,
      archive_type: 'hard'
    )
      @goal = goal
      @user = user
      @skip_notifications = skip_notifications
      @archive_type = archive_type
    end

    def process
      unless goal.user_ids.include?(user.id)
        raise UnauthorizedError.new(
                "#{user.id} doesnt have permission to archive Goal ##{goal.id}"
              )
      end
      archiver.process.tap { @xfer = archiver.xfer }
    end

    private

    def archiver
      @archiver ||=
        Subaccounts::Archiver.new(
          subaccount: goal,
          archiver: user,
          skip_notifications: skip_notifications,
          archive_type: archive_type
        )
    end
  end
end
