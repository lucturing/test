module Cards
  class InstantIssueVirtual
    attr_reader :account, :user, :cir, :card, :errors, :auto_activate

    def initialize(account:, user:, auto_activate: false)
      @account = account
      @user = user
      @auto_activate = auto_activate
      @errors = []
    end

    def process
      return unless account.has_ability?(:virtual_cards)
      existing_virtual_card_ids = account.cards.virtual.pluck(:id)

      issue_to_user

      if card && auto_activate
        activate
        return card
      end

      new_card_ids =
        account.reload.cards.virtual.pluck(:id) - existing_virtual_card_ids

      @card =
        if new_card_ids.one?
          Card.find_by(id: new_card_ids.first)
        elsif new_card_ids.length > 1
          Card.where(id: new_card_ids.first).order(:created_at).last
        end

      if card && auto_activate && card.status == 'unactivated'
        activate
        Notifications::Event.instrument(
          Notifications::Event::ACCOUNT_UPDATED,
          id: account.id,
          user_id: user.id,
          card_updated?: true
        )
      end

      card
    end

    def activate
      Updater
        .new(card: card, user: card.user)
        .update_status(new_status: 'active', skip_notification: true)
      card.reload
    end

    def recorder
      @record ||=
        Cards::IssuanceRecorder.new(
          user: user,
          account: account,
          skip_notifications: true,
          card_product: CardProduct.virtual_fbo_card_product,
          skip_auto_enqueue: true
        )
    end

    def issue_to_user
      @cir = recorder.issue_new_card
      unless cir && cir.persisted?
        msg = 'Virtual card issuing failed at issue record creation'
        @errors << { account_id: msg }
        Canary::Escalations::Sre.notify(
          msg,
          { account_id: account.id, user_id: user.id }
        )
        return nil
      end

      # will enqueue the job async if it fails
      Cards::IssueCardJob.new.perform(id: cir.id)
      @card = cir.reload.card
      if !card
        msg = "Card Issue Record #{cir.id} could not instant issue"
        @errors << { account_id: msg }
        Canary::Escalations::Sre.notify(msg, { id: cir.id })
      end

      card
    end
  end
end
