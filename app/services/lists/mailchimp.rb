module Lists
  class Mailchimp
    LISTS = { sent_with_love: '1c8c147d5b', joint_account: '08099df448' }

    IGNORED_EXCEPTION_TITLES = [
      'invalid resource',
      'member exists',
      'member in compliance state'
    ].freeze

    def online?
      ENV['MAILCHIMP_API_KEY'].present?
    end

    def client
      Gibbon::Request.new(api_key: ENV['MAILCHIMP_API_KEY'])
    end

    def valid_list?(list:)
      LISTS[list.to_sym].present?
    end

    def subscribe(email:, list:, merge_fields: {})
      list_id = LISTS[list.to_sym]
      if online?
        client.lists(list_id).members(Digest::MD5.hexdigest(email)).upsert(
          body: {
            email_address: email,
            status: 'subscribed',
            merge_fields: merge_fields
          }
        )
      else
        Rails.logger.debug('subscribe is offline')
        true
      end
    rescue ::Gibbon::MailChimpError => e
      if !e.title&.downcase.in?(IGNORED_EXCEPTION_TITLES)
        exc_inclusion =
          IGNORED_EXCEPTION_TITLES.map { |t| e.message.downcase.include?(t) }
        unless exc_inclusion.include?(true)
          Raven.capture_message(
            e.message,
            extra: {
              email: email, location: "#{self.class.name}#subscribe", error: e
            }
          )
        end
      end
      false
    end

    def unsubscribe(list:, email:)
      if online?
        client.lists(LISTS[list]).members(Digest::MD5.hexdigest(email)).update(
          body: { status: 'unsubscribed' }
        )
      else
        Rails.logger.debug('unsubscribe is offline')
        true
      end
    rescue ::Gibbon::MailChimpError => e
      if e.title != 'Member In Compliance State'
        Raven.capture_message(e.message, extra: { email: email })
      end
      false
    end
  end
end
