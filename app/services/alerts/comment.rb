module Alerts
  class Comment
    attr_reader :alert

    def initialize(user:, comment:, meta: {}, alert: nil)
      @user = user
      @comment = comment
      @convo = comment.conversation
      @meta = meta
      @alert = alert || find_alert
    end

    def read
      update_status(:read!)
    end

    def dismiss
      update_status(:dismiss!)
    end

    def action
      update_status(:action!)
    end

    def delete
      update_status(:delete!)
    end

    def create_or_update
      return if comment.blank?

      alert.tap do |a|
        update_params =
          {
            dismissed_at: nil,
            actioned_at: nil,
            deleted_at: nil,
            read_at: nil,
            event: a.event || event_type,
            title: title,
            subtitle: body
          }.tap { |hash| hash[:meta] = meta if meta.present? }

        a.update(update_params)
      end
    end

    private

    attr_reader :user, :comment, :convo, :meta

    def update_status(action)
      return if comment.blank?

      prior_alerts.map(&action)
      return unless alert.persisted? # Do not attempt to update missing alerts

      alert.tap do |a|
        a.update(title: a.title || title, subtitle: dismissed_body)
        a.send(action)
      end
    end

    def find_alert
      Alert
        .where('created_at::DATE = ?', Date.current)
        .find_or_initialize_by(
          context: Alert.contexts[:actionable],
          user: user,
          source: convo
        )
    end

    def prior_alerts
      alerts_for_convo = Alert.where(user: user, source: convo)
      return alerts_for_convo unless alert.persisted?

      alerts_for_convo.where.not(id: alert.id)
    end

    def unread_count
      convo
        .comments
        .left_outer_joins(:comment_read_receipts)
        .where.not(creator: user)
        .having(
          'COUNT(comment_read_receipts.id) FILTER (WHERE comment_read_receipts.user_id = ?) < 1',
          user.id
        )
        .group('comments.id')
        .length
    end

    def comments_made_today_count
      @comments_made_today ||=
        convo
          .comments
          .where('created_at::DATE = ?', Date.current)
          .where.not(creator: user)
          .count
    end

    def title
      name = comment.creator.is_a?(Admin) ? 'Zeta' : comment.creator.first_name
      "New 💌 from #{name}"
    end

    def dismissed_body
      if comments_made_today_count > 1
        "#{comments_made_today_count} messages #{
          convo.subject.present? ? "about #{convo.subject}" : ''
        }"
      else
        "#{convo.subject.present? ? "#{convo.subject}\n" : ''}#{
          comment.stripped_body.truncate(140)
        }"
      end
    end

    def body
      if unread_count == 1
        "#{convo.subject.present? ? "#{convo.subject}\n" : ''}#{
          comment.stripped_body.truncate(140)
        }"
      else
        "#{unread_count} new messages #{
          convo.subject.present? ? "about #{convo.subject}" : ''
        }"
      end
    end

    def event_type
      if comment.creator.is_a? Admin
        Activity::Conversations::NewAdminComment::EVENT
      else
        Activity::Conversations::NewComment::EVENT
      end
    end
  end
end
