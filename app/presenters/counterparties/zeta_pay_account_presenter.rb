module Counterparties
  class ZetaPayAccountPresenter
    # Serialized by Types::CounterpartyType
    # Never expose sensitive data here, as this type is
    # exposed to the user's partners.
    attr_reader :account, :serialized

    def initialize(account:)
      @account = account
      @serialized =
        OpenStruct.new(
          id: account.id,
          name: account.primary_user.name,
          email: account.primary_user.email,
          transferrable_type: 'Account',
          creator:
            User.new(
              id: account.primary_user.id,
              first_name: account.primary_user.first_name,
              last_name: account.primary_user.last_name,
              email: account.primary_user.email
            ),
          context: 'paysomeone',
          payment_method: 'zetapay',
          plaid_institution_name: ''
        )
    end

    # Allows for equality comparison in specs
    def ==(other)
      other.is_a?(self.class) && other.serialized.to_h == serialized.to_h
    end

    # Delegate all methods to info-restricted OpenStruct
    def method_missing(name, *args)
      serialized.send(name)
    end

    def respond_to?(name)
      # GraphQL uses this during serialization.
      # Mitigates RuntimeError: Failed to implement Counterparty.<method_name>
      serialized.respond_to?(name) || Counterparty.new.respond_to?(name)
    end
  end
end
