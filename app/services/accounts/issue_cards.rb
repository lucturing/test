module Accounts
  class IssueCards
    attr_reader :account,
                :modality,
                :errors,
                :cards,
                :user,
                :skip_issuable_check

    def initialize(
      account:,
      modality:,
      initiating_user: nil,
      skip_issuable_check: false
    )
      @account = account
      @modality = modality
      @user = initiating_user
      @skip_issuable_check = skip_issuable_check
      @cards = []
      @errors = []
    end

    def default_message
      'Card could not be issued at this time. Please contact your Zeta Concierge for assistance.'
    end

    def process
      if modality == CardProduct::PHYSICAL_KEY
        unless account.enabled_feature?(:physical_cards)
          @errors << default_message
          return false
        end
      end

      if user&.incomplete_info_change_request.present? &&
           user.incomplete_info_change_request.apply_to.include?(
             ::InfoChangeRequest::MAILING
           )
        @errors <<
          'Please complete your pending address change request before issuing a card.'
        return false
      end

      RedisMutex.with_lock("account-#{account.id}-issue_cards") do
        if user.present? &&
             user
               .card_issue_records
               .where(companion_id: nil)
               .joins(:card_product)
               .reload
               .where(
                 account: account,
                 card_products: {
                   modality: CardProduct::PHYSICAL_KEY
                 }
               )
               .exists?
          @errors <<
            'You have already been issued a card for this account. Please contact your Zeta Concierge for assistance.'
          return false
        end

        if account.reload.cards_issued_at? && !skip_issuable_check
          @errors << 'This account has already issued cards.'
          return false
        end

        account.owners.map do |owner|
          # Don't issue cards for users with cards already issued
          if owner
               .cards
               .physical
               .where(account: account, companion: nil)
               .reload
               .exists?
            next
          end

          # Don't issue cards for users with incomplete info change requests
          if owner.incomplete_info_change_request.present? &&
               owner.incomplete_info_change_request.apply_to.include?(
                 ::InfoChangeRequest::MAILING
               )
            next
          end

          recorder =
            Cards::IssuanceRecorder.new(
              user: owner,
              account: account,
              skip_auto_enqueue: true,
              card_product: card_product
            )
          cir = recorder.issue_new_card
          next if recorder.errors.present? || !cir.persisted?

          issuer = Cards::Issuer.new(card_issue_record: cir)
          result = issuer.process
          if issuer.card.blank?
            @errors << default_message
            next
          end
          @cards << issuer.card
        end
        unless account.cards_issued_at?
          # No need to set timestamp if already set or if no cards were issued
          account.update(cards_issued_at: Time.current) if @cards.present?
        end
      end
    rescue RedisMutex::LockError
      nil
    end

    def card_product
      @card_product ||=
        case modality
        when CardProduct::PHYSICAL_KEY
          CardProduct.default_physical(
            bank_client: account.bank_client,
            account_type: account.account_type
          )
        when CardProduct::VIRTUAL_KEY
          nil # not supported atm
        end
    end
  end
end
