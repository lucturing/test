module Mutations
  class IssueCard < BaseMutation
    self::Error = Class.new(StandardError)

    description 'Issue a card for this user and specified account'

    argument :account_id, ID, required: true
    argument :modality, Types::Enum::CardModalityType, required: false

    field :card, Types::CardType, null: true
    field :errors, [Types::ErrorType], null: true

    attr_reader :account_id, :modality

    def resolve(account_id:, modality: CardProduct::PHYSICAL_KEY)
      @account_id = account_id
      @modality = modality
      unless current_user.present?
        return(
          OpenStruct.new(
            card: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      if account.blank?
        ErrorLog.create(
          location: self.class.name,
          message:
            'User attempted to have a card issued for an account they do not have access to.',
          source: current_user,
          data: {
            account_id: account_id,
            app_version: current_app_version,
            ip: request_ip,
            user_agent: request_user_agent
          }
        )
        return respond_with_error 'Could not issue a card for this account.'
      end

      # only allow issuing first card on the account for now
      if current_user.cards.exists?(account: account, modality: modality)
        return(
          respond_with_error "This account has already been issued its first #{modality} card."
        )
      end
      OpenStruct.new(card: issue_card, errors: [])
    rescue Error => err
      ErrorLog.create(
        location: self.class.name,
        message: err.message,
        source: current_user,
        data: {
          account_id: account_id,
          modality: modality,
          creator_errors: recorder.errors,
          card_issue_record_id: card_issue_record ? card_issue_record.id : nil
        }
      )
      return respond_with_error
    end

    private

    def issue_card
      if card_issue_record.blank? || recorder.errors.present?
        raise Error, 'Card issue record creation failed'
      end

      issuer.process

      if card_issue_record.reload.card.blank?
        raise Error, 'Card issuance failed'
      end

      account.update(cards_issued_at: Time.current)

      card_issue_record.card
    end

    def card_issue_record
      @card_issue_record ||= recorder.issue_new_card
    end

    def recorder
      @recorder ||=
        Cards::IssuanceRecorder.new(
          user: current_user,
          account: account,
          skip_auto_enqueue: true,
          card_product: card_product
        )
    end

    def issuer
      @issuer ||= Cards::Issuer.new(card_issue_record: card_issue_record)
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

    def account
      @account ||= current_user.accounts.find_by(id: account_id)
    end

    def respond_with_error(
      msg = 'Could not issue a card for this account. Please try again later.'
    )
      OpenStruct.new(card: nil, errors: [error_response('account_id', msg)])
    end
  end
end
