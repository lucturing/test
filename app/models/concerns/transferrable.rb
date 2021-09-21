module Transferrable
  extend ActiveSupport::Concern

  included do
    ZETA_BOOK_KEY = 'zeta_book' unless defined?(ZETA_BOOK_KEY)
    ZETA_ACH_KEY = 'zeta_ach' unless defined?(ZETA_ACH_KEY)
    BOOK_KEY = 'book' unless defined?(BOOK_KEY)
    ACH_KEY = 'ach' unless defined?(ACH_KEY)
    WIRE_KEY = 'wire' unless defined?(WIRE_KEY)
    PROVIDERS = [
      ZETA_BOOK_KEY,
      ZETA_ACH_KEY,
      BOOK_KEY,
      ACH_KEY,
      WIRE_KEY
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

    def ensure_provider_and_limit
      derived_provider = Transfers::ProviderDeriver.which_for(self)
      if provider && provider == derived_provider
        # continue
      elsif provider && provider != derived_provider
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
      end

      self.limit_type =
        if provider == WIRE_KEY
          'wire'
        elsif provider == ACH_KEY
          if to_type == 'Counterparty'
            'ach_credit'
          elsif from_type == 'Counterparty'
            'ach_debit'
          end
        elsif provider == ZETA_ACH_KEY
          'zeta_ach'
        elsif provider == BOOK_KEY
          'book'
        elsif provider == ZETA_BOOK_KEY
          'zeta_book'
        else
          nil
        end
    end

    def ensure_account_id_is_set
      return if account_id
      self.account_id = involved_account.id
    end

    def involved_account
      if from_type == 'Account' && to_type == 'Account'
        from # this goes first - we always push from one account to another to avoid holds
      elsif to_type == 'Account'
        to
      elsif from_type == 'Account'
        from
      elsif to.is_a? Subaccount
        to.account
      elsif from.is_a? Subaccount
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

    def wire?
      ensure_provider_and_limit unless provider
      provider == WIRE_KEY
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

    def direction
      return 'credit' if to_type == 'Counterparty'
      return 'debit' if from_type == 'Counterparty'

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
