module Transactions
  class Ownership
    attr_reader :tx, :user

    def initialize(tx, user)
      @tx = tx
      @user = user
    end

    def ownership
      return nil if tx.blank?

      return 'zeta' if tx.is_zeta_ownership? || tx.zeta_ownership

      return 'shared' unless tx.owner_id && user&.id
      return 'companion' if tx.owner_type == Companion.name
      user.id == tx.owner_id ? 'personal' : 'partner'
    end
  end
end
