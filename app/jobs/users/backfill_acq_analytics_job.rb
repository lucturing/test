# WARNING - dont run this unless you know what youre doing
module Users
  class BackfillAcqAnalyticsJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      unless id
        has_events =
          AnalyticsEvent.where(name: 'ApplicationStarted').pluck(:user_id)
        user_ids =
          User.where(user_type: 'primary').where.not(id: has_events).pluck(:id)
        user_ids.map do |user_id|
          BackfillAcqAnalyticsJob.perform_later(id: user_id)
        end
        return true
      end

      user = User.find(id)
      return unless user.user_type == 'primary'

      # ApplicationStarted
      AnalyticsEvent.create(
        user: user,
        name: 'ApplicationStarted',
        created_at: user.created_at
      )

      # P2_Claimed
      partner = user.partners.order(:created_at).first
      if partner
        AnalyticsEvent.create(
          user: user,
          name: 'P2_Claimed',
          created_at: partner.created_at
        )
      end

      # P2_Invited
      inv = user.invitations.order(:created_at).first
      if inv
        AnalyticsEvent.create(
          user: user,
          name: 'P2_Invited',
          created_at: inv.created_at
        )
      end

      # ApplicationSubmitted
      return unless user.account_applications.present?
      AnalyticsEvent.create(
        user: user,
        name: 'ApplicationSubmitted',
        created_at: user.account_applications.order(:id).first.created_at
      )

      # ApplicationApproved
      first_account = user.accounts.order(:created_at).first

      # STOP if theres no account for the user - everything below is account oriented
      return unless first_account

      AnalyticsEvent.create(
        user: user,
        name: 'ApplicationApproved',
        created_at: first_account.created_at
      )

      # Auto_Transfer_Created
      recurring =
        RecurringTransfer
          .where(account: first_account, from_type: 'Counterparty')
          .order(:created_at)
          .first
      if recurring
        AnalyticsEvent.create(
          user: user,
          name: 'Auto_Transfer_Created',
          created_at: recurring.created_at
        )
      end

      # First_DD
      dd = first_account.trans.direct_deposit.order(:created_at).first
      if dd
        AnalyticsEvent.create(
          user: user,
          name: 'First_DD',
          created_at: dd.created_at
        )
      end

      # Funding_Initiated
      first_card = first_account.cards.physical.order(:created_at).first
      if first_card
        AnalyticsEvent.create(
          user: user,
          name: 'Funding_Initiated',
          created_at: first_card.created_at
        )
      end

      # Funding_24_hours
      first_xfer =
        Transfer
          .where(account: first_account, from_type: 'Counterparty')
          .order(:created_at)
          .first
      if first_xfer &&
           first_xfer.created_at.before?(first_account.created_at + 24.hours)
        AnalyticsEvent.create(
          user: user,
          name: 'Funding_24_hours',
          created_at: first_xfer.created_at
        )
      end

      # First_Time_Funding
      if first_account.initially_funded_at
        AnalyticsEvent.create(
          user: user,
          name: 'First_Time_Funding',
          created_at: first_account.initially_funded_at
        )
      end

      if first_account.closed_at && user.accounts.open.empty?
        AnalyticsEvent.create(
          user: user,
          name: 'Closed_Account',
          created_at: first_account.closed_at
        )
      end
    end
  end
end
