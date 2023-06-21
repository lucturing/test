module PaySomeone
  class TargetableQuery
    attr_reader :user, :payment_method
    def initialize(user:, payment_method: Transfer::ACH_KEY)
      @user = user
      @payment_method = payment_method
    end

    def results
      return [] unless user
      case payment_method
      when 'zetapay'
        # TODO: constantize zetapay
        Account
          .open
          .individual
          .zeta_pay_eligible
          .joins(:owners)
          .where(owners: { id: user.partners.pluck(:id) })
          .map do |account|
            Counterparties::ZetaPayAccountPresenter.new(account: account)
          end
      else
        counterparties
      end
    end

    def counterparties
      ::Counterparty.active.visible.where(
        creator: user,
        context: ::PaySomeone::Query::CONTEXT,
        payment_method: payment_method
      )
    end
  end
end
