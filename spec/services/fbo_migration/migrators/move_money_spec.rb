require 'rails_helper'

RSpec.describe FboMigration::Migrators::MoveMoney do
  let_it_be(:user) { create :user, :with_partner }
  let_it_be(:fbo_account) do
    create :account, :fbo, owners: [user, user.partner]
  end
  let_it_be(:miser_account) do
    create :account,
           :miser,
           owners: [user, user.partner],
           migrated_to: fbo_account,
           team: create(:team)
  end
  let_it_be(:migration) do
    user.create_fbo_pending_migration!(
      ssn_last_4: '4321',
      ssn_token: 'tkn_4321',
      account: miser_account,
      status: 'move_money_started'
    )
  end
  let_it_be(:partner_migration) do
    user.partner.create_fbo_pending_migration!(
      ssn_last_4: '1234',
      ssn_token: 'tkn_1234',
      account: miser_account,
      status: 'partner_funding_completed'
    )
  end

  subject do
    described_class.new(
      user: user,
      from_account: miser_account,
      to_account: fbo_account
    )
  end

  describe '#process' do
    let(:funding_calculator) do
      instance_double(
        'FboMigration::FundsTransferCalculator',
        total_to_transfer: 1_234_567
      )
    end

    context 'when partner has moved their money already' do
      let(:partner_migrator) do
        described_class.new(user: user.partner, from_account: miser_account)
      end

      before { partner_migrator.process }

      it 'does not schedule another transfer' do
        expect { subject.process }.to_not change { Transfer.book.count }
      end

      it 'updates the users status accurately' do
        expect { subject.process }.to(
          change { migration.reload.status }
            .from('move_money_started')
            .to('move_money_completed')
        )
      end

      it 'does not change partner status' do
        expect { subject.process }.to_not(
          change { partner_migration.reload.status }
        )
      end
    end

    before do
      allow(FboMigration::FundsTransferCalculator).to receive(:for)
        .with(miser_account)
        .and_return(funding_calculator)
    end

    it 'moves the correct amount of money to the new account',
       :aggregate_failures do
      expect { subject.process }.to change { Transfer.zeta_ach.count }.by(1)
      expect(ErrorLog.all).to be_blank
      expect(Transfer.zeta_ach.last).to have_attributes(
        to: fbo_account,
        from: miser_account,
        amount_in_cents: 1_234_567,
        creator: user
      )
    end

    it 'records the correct status for user' do
      expect { subject.process }.to(
        change { user.fbo_pending_migration.status }
          .from('move_money_started')
          .to('move_money_completed')
      )
    end

    it 'records the funding transfer started for both users' do
      expect { subject.process }.to(
        change do
            miser_account
              .fbo_pending_migrations
              .reload
              .map do |m|
                m.slice(:funding_transfer_id, :funding_transfer_initiated)
              end
          end
          .from(
            [
              {
                'funding_transfer_id' => nil,
                'funding_transfer_initiated' => false
              },
              {
                'funding_transfer_id' => nil,
                'funding_transfer_initiated' => false
              }
            ]
          )
          .to(
            [
              {
                'funding_transfer_id' => a_kind_of(Integer),
                'funding_transfer_initiated' => true
              },
              {
                'funding_transfer_id' => a_kind_of(Integer),
                'funding_transfer_initiated' => true
              }
            ]
          )
      )
    end

    it 'sets the old team to limited' do
      expect { subject.process }.to change {
          miser_account.team.feature_limited
        }
        .from(false)
        .to(true)
    end

    context 'total to transfer is 0' do
      let(:funding_calculator) do
        instance_double(
          'FboMigration::FundsTransferCalculator',
          total_to_transfer: 0
        )
      end

      it 'does not make a transfer' do
        expect { subject.process }.to_not change { Transfer.count }
        expect(ErrorLog.all).to be_blank
      end

      it 'updates the users status accurately' do
        expect { subject.process }.to(
          change { migration.reload.status }
            .from('move_money_started')
            .to('move_money_completed')
        )
      end
    end

    context 'transfer errors' do
      let_it_be(:fbo_account) { create :account }

      it 'records the error', :aggregate_failures do
        expect { subject.process }.to_not change { Transfer.count }
        expect(ErrorLog.last).to have_attributes(
          location: "#{described_class.name}#process",
          message: 'Unable to schedule transfer for $12,345.67',
          data: {
            user_id: user.id,
            from_account_id: miser_account.id,
            to_account_id: fbo_account.id
          }.stringify_keys,
          source: miser_account
        )
      end

      it 'records the correct status for both users FBO migration records' do
        expect { subject.process }.to(
          change do
              [
                user.fbo_pending_migration.reload.status,
                user.partner.fbo_pending_migration.reload.status
              ]
            end
            .from(%w[move_money_started partner_funding_completed])
            .to(%w[move_money_error move_money_error])
        )
      end

      it 'does not change funding transfer fields' do
        expect { subject.process }.to_not(
          change do
            miser_account
              .fbo_pending_migrations
              .reload
              .map do |m|
                m.slice(:funding_transfer_id, :funding_transfer_initiated)
              end
          end.from(
            [
              {
                'funding_transfer_id' => nil,
                'funding_transfer_initiated' => false
              },
              {
                'funding_transfer_id' => nil,
                'funding_transfer_initiated' => false
              }
            ]
          )
        )
      end
    end
  end
end
