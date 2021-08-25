module Cards
  class InstantIssueVirtual
    attr_reader :account, :user, :cir, :card, :errors

    def initialize(account:, user:)
      @account = account
      @user = user
      @errors = []
    end

    def process
      return unless account.has_ability?(:virtual_cards)
      existing_virtual_card_ids = account.cards.virtual.pluck(:id)

      issue_to_user

      return card if card

      new_card_ids =
        account.reload.cards.virtual.pluck(:id) - existing_virtual_card_ids

      @card =
        if new_card_ids.one?
          Card.find_by(id: new_card_ids.first)
        elsif new_card_ids.length > 1
          Card.where(id: new_card_ids.first).order(:created_at).last
        end

      card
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
      @cir = recorder.issue_first_card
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
