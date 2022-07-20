module Transferrable
  extend ActiveSupport::Concern

  included do
    PROCESSABLE_TYPES = %w[
      Subaccount
      Goal
      Counterparty
      Account
      InternalAccount
      BillReserve
    ] unless defined?(PROCESSABLE_TYPES)
    ACH_KEY = 'ach' unless defined?(ACH_KEY)
    BOOK_KEY = LimitRestriction::BOOK_KEY unless defined?(BOOK_KEY)
    CHECK_ISSUE_KEY = LimitRestriction::CHECK_ISSUE_KEY unless defined?(
      CHECK_ISSUE_KEY
    )
    WIRE_KEY = LimitRestriction::WIRE_KEY unless defined?(WIRE_KEY)
    ZETA_ACH_KEY = LimitRestriction::ZETA_ACH_KEY unless defined?(ZETA_ACH_KEY)
    ZETA_BOOK_KEY = LimitRestriction::ZETA_BOOK_KEY unless defined?(
      ZETA_BOOK_KEY
    )

    PROVIDERS = [
      ACH_KEY,
      BOOK_KEY,
      CHECK_ISSUE_KEY,
      WIRE_KEY,
      ZETA_BOOK_KEY,
      ZETA_ACH_KEY
    ] unless defined?(PROVIDERS)

    belongs_to :from, polymorphic: true
    belongs_to :to, polymorphic: true
    belongs_to :account, optional: true
    has_many :disbursements, as: :source

    validates_presence_of :amount_in_cents,
                          :from_type,
                          :from_id,
                          :to_type,
                          :to_id,
                          :creator_id

    validates :amount_in_cents, numericality: { greater_than_or_equal_to: 0 }

    before_create :ensure_account_id_is_set
    before_validation :ensure_provider_and_limit

    PROVIDERS.map do |provider|
      scope provider.to_sym, -> { where(provider: provider) }
    end

    scope :ach_debit,
          -> { ach.where(limit_type: LimitRestriction::ACH_DEBIT_KEY) }

    def ensure_provider_and_limit
      set_provider
      set_limit_type
    end

    def set_provider
      derived_provider = Transfers::ProviderDeriver.which_for(self)
      if derived_provider == 'unknown'
        self.provider = derived_provider
        ErrorLog.create(
          location: "#{self.class}#ensure_provider_and_limit",
          message: "Transfer #{id} is cannot determine its provider",
          data: {
            id: id,
            provider: provider,
            derived_provider: derived_provider,
            from_id: from_id,
            from_type: from_type,
            to_id: to_id,
            to_type: to_type
          },
          source: persisted? ? self : nil
        )
      elsif provider && provider == derived_provider
        # continue
      elsif provider && provider != derived_provider && provider != 'unknown'
        unless ENV['SERVER_ENV'] == 'preprod'
          if persisted?
            ErrorLog.create(
              location: "#{self.class}#ensure_provider_and_limit",
              message: "Transfer #{id} is trying to change providers",
              data: {
                id: id,
                provider: provider,
                derived_provider: derived_provider
              },
              source: self
            )
          end
        end
      else
        self.provider = derived_provider
        self.service = 'sameday' if provider == 'wire' || provider == 'zeta_ach'
      end
    end

    def set_limit_type
      self.limit_type = Transfers::LimitTypeDeriver.which_for(self)
      unless limit_type
        ErrorLog.create(
          location: "#{self.class}#ensure_provider_and_limit",
          message: "Transfer #{id} could not set its limit type",
          data: {
            id: id
          },
          source: self
        )
      end
    end

    def ensure_account_id_is_set
      return if account_id
      self.account_id = involved_account.id
    end

    def involved_account
      if from.is_a?(Account) && to.is_a?(Account)
        from # this goes first - we always push from one account to another to avoid holds
      elsif to.is_a?(Account)
        to
      elsif from.is_a?(Account)
        from
      elsif from.is_a?(Subaccount) && to.is_a?(Subaccount)
        from.account # this goes first - we always push from account to account
      elsif to.is_a?(Subaccount)
        to.account
      elsif from.is_a?(Subaccount)
        from.account
      else
        nil
      end
    end

    def internal_book?
      ensure_provider_and_limit unless provider
      provider == ZETA_BOOK_KEY
    end

    def external_book?
      ensure_provider_and_limit unless provider
      provider == BOOK_KEY
    end

    def ach?
      ensure_provider_and_limit unless provider
      provider == ACH_KEY
    end

    def ach_pull?
      ach? && direction == 'debit' && from.is_a?(Counterparty)
    end

    def zeta_ach?
      ensure_provider_and_limit unless provider
      provider == ZETA_ACH_KEY
    end

    def wire?
      ensure_provider_and_limit unless provider
      provider == WIRE_KEY
    end

    def check?
      ensure_provider_and_limit unless provider
      provider == CHECK_ISSUE_KEY
    end

    def internal_ach?
      ensure_provider_and_limit unless provider
      provider == ZETA_ACH_KEY
    end

    def for_goal?(id:)
      return true if to_type == 'Goal' && to_id == id.to_i
      return true if from_type == 'Goal' && from_id == id.to_i
      return false if disbursements.none?
      is_for = false
      disbursements
        .first
        .effects
        .map do |e|
          is_for = true if e['to_type'] == 'Goal' && e['to_id'].to_i == id.to_i
        end
      is_for
    end

    # 🚨 This is the opposite of what you think!! 🚨
    # Direction means "what am I doing to the `to` field."
    # For directions that make sense on UIs and to humans, use Transfer#account_direction
    def direction
      return 'credit' if to_type == 'Counterparty'
      return 'debit' if from_type == 'Counterparty'

      if from.is_a?(Account) && to.is_a?(Account) &&
           from.bank_client != to.bank_client
        return from.id == account.id ? 'credit' : 'debit'
      end

      if from_type == 'Account' && to.is_a?(Subaccount)
        'credit'
      elsif from.is_a?(Subaccount) && to_type == 'Account'
        'debit'
      else
        'credit'
      end
    end

    def external?
      from_type == 'Counterparty' || to_type == 'Counterparty'
    end

    def external_deposit?
      external? && from_type == 'Counterparty'
    end

    def external_withdrawal?
      external? && to_type == 'Counterparty'
    end
  end
end
