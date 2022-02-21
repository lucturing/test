require 'rails_helper'

RSpec.describe Reports::Handlers::UserIndexRow do
  let(:user) { create :user, :with_partner, :with_account }

  let(:report) do
    Report.create(generation_date: Date.today, requester: create(:admin))
  end

  let(:subject) do
    described_class.new(user: user, generation_date: report.generation_date)
  end

  describe '#new' do
    it 'requires a user and generation date' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#to_h' do
    context 'contact_data' do
      it 'includes the correct info...'
    end

    context 'application_data' do
      it 'includes the correct info...'
    end

    context 'engagement_data' do
      context 'push notifications' do
        it 'includes the correct info if no active device tokens exist' do
          expect(subject.to_h).to include(
            { 'Push notifications enabled' => false }
          )
        end

        it 'includes the correct info if active device tokens exist' do
          create(:device_token, user: user)
          expect(subject.to_h).to include(
            { 'Push notifications enabled' => true }
          )
        end
      end
    end

    context 'account_data' do
      it 'includes the correct info...'

      context 'when user has several accounts' do
        let(:user) { create :user }
        let!(:fbo_account) do
          create :account, status: 'open', owners: [user], created_at: 1.day.ago
        end
        let!(:miser_account) do
          create :account,
                 :miser,
                 status: 'open',
                 owners: [user],
                 created_at: 1.year.ago
        end
        let!(:closed_account) do
          create :account,
                 :miser,
                 status: 'closed',
                 owners: [user, create(:user)],
                 created_at: 1.month.ago,
                 closed_at: 1.week.ago
        end

        it 'chooses the earliest account to display' do
          expect(subject.to_h).to include(
            {
              'Account Status' => 'open',
              'Account Created At' => miser_account.created_at.to_date
            }
          )
        end
      end
    end

    context 'fbo opt in data' do
      it 'includes the correct info without opt in' do
        expect(subject.to_h).to include(
          { 'FBO Opted In' => false, 'FBO Migration Completed' => false }
        )
      end

      it 'includes the correct info when opted in' do
        [user, user.partner].each do |u|
          u.create_fbo_pending_migration!(
            ssn_token: 'ssn_token',
            ssn_last_4: 'ssn_last_4',
            account: user.accounts.first
          )
        end

        expect(subject.to_h).to include(
          { 'FBO Opted In' => true, 'FBO Migration Completed' => false }
        )
      end

      it 'includes the correct info when migrated' do
        [user, user.partner].each do |u|
          u.create_fbo_pending_migration!(
            ssn_token: 'ssn_token',
            ssn_last_4: 'ssn_last_4',
            account: user.accounts.first,
            status: :completed
          )
        end

        expect(subject.to_h).to include(
          { 'FBO Opted In' => true, 'FBO Migration Completed' => true }
        )
      end
    end

    context 'user and partner data' do
      context 'no one has cards yet' do
        it 'includes the correct info' do
          expect(subject.to_h).to include(
            {
              'Activated Physical Cards' => 0,
              'Card Tx Count (30 days)' => 0,
              'Card Tx Interchange (1.0%, 30 days)' => '$0.00',
              'Card Tx Sum (30 days)' => '$0.00'
            }
          )
        end
      end

      context 'one user w/spend & card' do
        let!(:card) { create :card, user: user, status: 'active' }
        let!(:card_tx) do
          create :tran,
                 :posted_card,
                 account: user.accounts.last,
                 card: card,
                 amount_in_cents: -25_00
        end
        it 'includes the correct info' do
          expect(subject.to_h).to include(
            {
              'Activated Physical Cards' => 1,
              'Card Tx Count (30 days)' => 1,
              'Card Tx Interchange (1.0%, 30 days)' => '$0.25',
              'Card Tx Sum (30 days)' => '$25.00'
            }
          )
        end
      end

      context 'both users w/spend & card' do
        let!(:card) { create :card, user: user, status: 'active' }
        let!(:card2) { create :card, user: user.partner, status: 'active' }
        let!(:card_tx) do
          create :tran,
                 :posted_card,
                 account: user.accounts.last,
                 card: card,
                 amount_in_cents: -30_00
        end
        let!(:card_tx_2) do
          create :tran,
                 :posted_card,
                 account: user.accounts.last,
                 card: card2,
                 amount_in_cents: -10_00
        end
        it 'includes the correct info' do
          expect(subject.to_h).to include(
            {
              'Activated Physical Cards' => 2,
              'Card Tx Count (30 days)' => 2,
              'Card Tx Interchange (1.0%, 30 days)' => '$0.40',
              'Card Tx Sum (30 days)' => '$40.00'
            }
          )
        end
      end
    end

    context 'version_data' do
      it 'includes the correct info...'
    end
  end
end
