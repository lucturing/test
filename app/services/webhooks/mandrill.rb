module Webhooks
  class Mandrill
    attr_reader :record, :params, :analytics_events

    def initialize(record:)
      @record = record
      @params = OpenStruct.new(record.params)
      @analytics_events = []
    end

    def process
      JSON
        .parse(params.mandrill_events)
        .map do |event|
          next unless %w[click open send].include?(event['event'])

          user = User.find_by(email: event.dig('msg', 'email'))
          next if !user
          instances =
            if event['event'] == 'click'
              event.dig('msg', 'clicks')
            elsif event['event'] == 'open'
              event.dig('msg', 'opens')
            else
              [event]
            end

          event_name =
            case event['event']
            when 'click'
              'email-click'
            when 'send'
              'email-received'
            when 'open'
              'email-open'
            else
              'email'
            end

          instances.map do |instance|
            @analytics_events <<
              AnalyticsEvent.create(
                user: user,
                name: event_name,
                data: event_data(event),
                target: 'mixpanel',
                source: 'email'
              )
          end
        end
    end

    def event_data(event)
      base = {
        name: event['msg']['tags'].join(','),
        sent_on: Time.at(event['msg']['ts'].to_i).iso8601,
        ip: event['ip'],
        subject: event['msg']['subject']
      }
      event['event'] == 'click' ? base.merge(click_target: event['url']) : base
    end
  end
end
