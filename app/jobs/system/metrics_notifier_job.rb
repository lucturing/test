module System
  class MetricsNotifierJob < ActiveJob::Base
    queue_as :low

    def perform
      return if ENV['SERVER_ENV'] != 'production'
      start_time = 1.day.ago.beginning_of_day
      end_time = start_time.end_of_day

      apps = AccountApplication.where(created_at: start_time..end_time)
      data = {
        'New Application Starts' =>
          User.where(created_at: start_time..end_time, user_type: 'primary')
            .count,
        'New Invitations Created' =>
          Invitation.where(created_at: start_time..end_time).count,
        'Invitations Claimed' =>
          Invitation.where(claimed_at: start_time..end_time).count,
        'New Applications Submitted' => apps.count,
        'New Applications Approved' => apps.where(status: 'approved').count,
        'New Applications Rejected' => apps.where(status: 'rejected').count,
        'New Cards Issued' =>
          Card.where(created_at: start_time..end_time).count,
        'New Accounts Funded' =>
          Account.where(cards_issued_at: start_time..end_time).count,
        'New (Real) Debit Transactions' =>
          Tran
            .real
            .not_hold
            .debit
            .where(occurred_at: start_time..end_time)
            .count
      }

      msg = "=========================\n\n"
      msg +=
        "*Daily Metrics Time*\n _#{
          start_time.strftime('%b %d %Y at %H:%M %z')
        }_ to _#{end_time.strftime('%b %d %Y at %H:%M %z')}_\n\n"
      msg += '```'
      data.map { |k, v| msg += "#{k} - #{v}\n" }
      msg += '```'
      quote = Quote.all.sample(1).first
      msg += "\n_#{quote.title}_ - *#{quote.author}*"
      msg += "\n\n=========================\n\n"

      SlackNotifier.send(msg, eng: true)
    end
  end
end
