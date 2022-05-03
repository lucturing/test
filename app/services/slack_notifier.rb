class SlackNotifier
  class << self
    def enabled?
      ENV.fetch('ENABLE_SLACK', 'false') == 'true'
    end

    def send(
      message,
      channel: nil,
      eng: false,
      user_activity: false,
      blocks: []
    )
      return true unless enabled?
      connection(eng: eng, user_activity: user_activity, channel: channel).send(
        message: message,
        prepend_env: !user_activity,
        blocks: blocks
      )
    end

    def connection(eng: false, user_activity: false, channel: nil)
      if channel
        case channel
        when :eng
          return engineering_connection
        when :user_activity
          return user_activity_connection
        when :cx
          return cx_connection
        when :survey
          return survey_response_connection
        end
      else
        return engineering_connection if eng
        return user_activity_connection if user_activity
        cx_connection
      end
    end

    private

    def user_activity_connection
      Slack::Channel.new(url: ENV.fetch('SLACK_USER_WEBHOOK_URL', ''))
    end

    def cx_connection
      Slack::Channel.new(url: ENV.fetch('SLACK_BOT_WEBHOOK_URL', ''))
    end

    def engineering_connection
      Slack::Channel.new(url: ENV.fetch('SLACK_ENG_WEBHOOK_URL', ''))
    end

    def survey_response_connection
      Slack::Channel.new(url: ENV.fetch('SLACK_SURVEY_WEBHOOK_URL', ''))
    end
  end
end
