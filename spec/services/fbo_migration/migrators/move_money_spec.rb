require 'rails_helper'

RSpec.describe FboMigration::Migrators::MoveMoney do
  let_it_be(:user) { create :user, :with_partner }
  let_it_be(:fbo_account) { create :account, :fbo, owners: [user] }
  let_it_be(:miser_account) do
    create :account, :miser, owners: [user], migrated_to: fbo_account
  end
  let_it_be(:migration) do
    user.create_fbo_pending_migration!(
      account: miser_account,
      status: 'move_money_started'
    )
  end
  let_it_be(:partner_migration) do
    user.partner.create_fbo_pending_migration!(
      account: miser_account,
      status: 'move_money_started'
    )
  end

  subject do
    described_class.new(
      user: user,
      from_account: miser_account,
      to_account: fbo_account
    )
  end

  describe '#migrate!' do
    let(:funding_calculator) do
      instance_double(
        'FboMigration::FundsTransferCalculator',
        total_to_transfer: 1_234_567
      )
    end

    before do
      allow(FboMigration::FundsTransferCalculator).to receive(:for)
        .with(miser_account)
        .and_return(funding_calculator)
    end

    it 'moves the correct amount of money to the new account',
       :aggregate_failures do
      expect { subject.migrate! }.to change { Transfer.book.count }.by(1)
      expect(ErrorLog.all).to be_blank
    end

    it 'records the correct status for both users FBO migration records'

    context 'total to transfer is 0' do
      it 'does not make a book transfer'
      it 'records the correct status for both users FBO migration records'
    end

    context 'book transfer errors' do
      it 'records the correct status for both users FBO migration records'
    end
  end
end
