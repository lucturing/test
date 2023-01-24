require 'rails_helper'

RSpec.describe Analytics::Tracker do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  let(:ip_address) { '123.456.78.910' }

  subject { described_class.new(user: user, ip_address: ip_address) }

  describe '#track_p2_claimed' do
    context 'this is the users first account' do
      let!(:user) { create :user }

      it 'calls the right services to track this event' do
        expect(Analytics::BranchTrackEventJob).to receive(:perform_later).with(
          global_id: user.global_id,
          event: 'P2_Claimed',
          ip: ip_address
        )

        expect_any_instance_of(Analytics::Clients::Facebook).to(
          receive(:log_event).with(user: user, event_name: 'P2_Claimed')
        )

        expect_any_instance_of(Analytics::Clients::Ga).to(
          receive(:log_event).with(user: user, event_name: 'P2_Claimed')
        )
        subject.track_p2_claimed
      end

      it 'stores an analytics event' do
        expect { subject.track_p2_claimed }.to change(AnalyticsEvent, :count)
          .by(1)
      end
    end

    context 'this is not the users first account' do
      it 'does not track this event' do
        expect(Analytics::BranchTrackEventJob).to_not receive(:perform_later)
        expect_any_instance_of(Analytics::Clients::Facebook).to_not(
          receive(:log_event)
        )
        expect_any_instance_of(Analytics::Clients::Ga).to_not(
          receive(:log_event)
        )
        subject.track_p2_claimed
      end
    end
  end

  describe '#track_p2_invited' do
    context 'this is the users first account' do
      let!(:user) { create :user }

      it 'calls the right services to track this event' do
        expect(Analytics::Clients::Branch).to receive(:track_custom).with(
          global_id: user.global_id,
          event: 'P2_Invited',
          ip: ip_address
        )

        expect_any_instance_of(Analytics::Clients::Facebook).to(
          receive(:log_event).with(user: user, event_name: 'P2_Invited')
        )

        expect_any_instance_of(Analytics::Clients::Ga).to(
          receive(:log_event).with(user: user, event_name: 'P2_Invited')
        )
        expect { subject.track_p2_invited }.to change { AsyncClientEvent.last }
          .from(nil)
          .to(
            an_object_having_attributes(
              user: user,
              name: 'P2_Invited',
              target: 'firebase'
            )
          )
      end
    end

    context 'this is not the users first account' do
      it 'does not track this event' do
        expect(Analytics::BranchTrackEventJob).to_not receive(:perform_later)
        expect_any_instance_of(Analytics::Clients::Facebook).to_not(
          receive(:log_event)
        )
        expect_any_instance_of(Analytics::Clients::Ga).to_not(
          receive(:log_event)
        )
        subject.track_p2_invited
      end
    end
  end

  describe '#track_auto_transfer_created' do
    let!(:rt) { create :recurring_transfer, creator: user, account: account }

    it 'calls the right services to track this event' do
      expect(Analytics::Clients::Branch).to receive(:track_custom).with(
        global_id: user.global_id,
        event: 'Auto_Transfer_Created',
        ip: ip_address
      )

      expect_any_instance_of(Analytics::Clients::Facebook).to(
        receive(:log_event).with(
          user: user,
          event_name: 'Auto_Transfer_Created'
        )
      )

      expect_any_instance_of(Analytics::Clients::Ga).to(
        receive(:log_event).with(
          user: user,
          event_name: 'Auto_Transfer_Created'
        )
      )
      expect {
        subject.track_auto_transfer_created(recurring_transfer: rt)
      }.to change { AsyncClientEvent.last }
        .from(nil)
        .to(
          an_object_having_attributes(
            user: user,
            name: 'Auto_Transfer_Created',
            target: 'firebase'
          )
        )
    end

    context 'previous recurring transfers exist' do
      let!(:other_rt) do
        create :recurring_transfer, creator: user, account: account
      end

      it 'does not track this event' do
        expect(Analytics::Clients::Branch).to_not receive(:track_custom)
        expect_any_instance_of(Analytics::Clients::Facebook).to_not(
          receive(:log_event)
        )
        expect_any_instance_of(Analytics::Clients::Ga).to_not(
          receive(:log_event)
        )
        expect {
          subject.track_auto_transfer_created(recurring_transfer: rt)
        }.to_not change { AsyncClientEvent.count }
      end
    end
  end

  describe 'track_funding_initiated' do
    context 'user has a preexisting account with cards issued' do
      let!(:preexisting) do
        create :account, cards_issued_at: 1.minute.ago, owners: [user]
      end

      it 'does not track this event' do
        expect(Analytics::Clients::Branch).to_not receive(:track_custom)
        expect(Analytics::Clients::Branch).to_not receive(:track_standard)
        expect { subject.track_funding_initiated(account: account) }.to_not(
          change { AsyncClientEvent.count }
        )
      end
    end

    context 'it has been more than 24 hours since account creation' do
      before { account.update(created_at: 25.hours.ago) }

      it 'calls the right services to track this event' do
        expect(Analytics::Clients::Branch).to receive(:track_custom).with(
          global_id: user.global_id,
          event: 'Funding_Initiated',
          ip: ip_address
        )

        expect(Analytics::Clients::Branch).to receive(:track_standard).with(
          global_id: user.global_id,
          event: 'PURCHASE',
          ip: ip_address
        )

        expect { subject.track_funding_initiated(account: account) }.to change {
            AsyncClientEvent.last
          }
          .from(nil)
          .to(
            an_object_having_attributes(
              user: user,
              name: 'Funding_Initiated',
              target: 'firebase'
            )
          )
      end
    end

    context 'it has been less than 24 hours since account creation' do
      before { account.update(created_at: 23.hours.ago) }

      it 'calls the right services to track this event' do
        expect(Analytics::Clients::Branch).to receive(:track_custom).with(
          global_id: user.global_id,
          event: 'Funding_Initiated',
          ip: ip_address
        )

        expect(Analytics::Clients::Branch).to receive(:track_standard).with(
          global_id: user.global_id,
          event: 'PURCHASE',
          ip: ip_address
        )

        expect(Analytics::Clients::Branch).to receive(:track_custom).with(
          global_id: user.global_id,
          event: 'Funding_24_hours',
          ip: ip_address
        )

        expect_any_instance_of(Analytics::Clients::Facebook).to(
          receive(:log_event).with(user: user, event_name: 'Funding_24_hours')
        )

        expect_any_instance_of(Analytics::Clients::Ga).to(
          receive(:log_event).with(user: user, event_name: 'Funding_24_hours')
        )

        expect { subject.track_funding_initiated(account: account) }.to change {
            AsyncClientEvent.last(2)
          }
          .from([])
          .to(
            a_collection_containing_exactly(
              an_object_having_attributes(
                user: user,
                name: 'Funding_Initiated',
                target: 'firebase'
              ),
              an_object_having_attributes(
                user: user,
                name: 'Funding_24_hours',
                target: 'firebase'
              )
            )
          )
      end
    end
  end

  describe '#track_first_time_funded' do
    it 'calls the right services to track this event' do
      expect(Analytics::Clients::Branch).to receive(:track_custom).with(
        global_id: user.global_id,
        event: 'First_Time_Funding',
        ip: ip_address
      )

      expect_any_instance_of(Analytics::Clients::Facebook).to(
        receive(:log_event).with(user: user, event_name: 'First_Time_Funding')
      )

      expect_any_instance_of(Analytics::Clients::Ga).to(
        receive(:log_event).with(user: user, event_name: 'First_Time_Funding')
      )
      expect { subject.track_first_time_funded(account: account) }.to change {
          AsyncClientEvent.last
        }
        .from(nil)
        .to(
          an_object_having_attributes(
            user: user,
            name: 'First_Time_Funding',
            target: 'firebase'
          )
        )
    end

    context 'user has another funded account' do
      let!(:preexisting) do
        create :account, initially_funded_at: 1.minute.ago, owners: [user]
      end

      it 'does not track this event' do
        expect(Analytics::Clients::Branch).to_not receive(:track_custom)
        expect_any_instance_of(Analytics::Clients::Facebook).to_not(
          receive(:log_event)
        )
        expect_any_instance_of(Analytics::Clients::Ga).to_not(
          receive(:log_event)
        )
        expect { subject.track_first_time_funded(account: account) }.to_not(
          change { AsyncClientEvent.count }
        )
      end
    end
  end

  describe '#track_direct_deposit' do
    it 'calls the right services to track this event' do
      expect(Analytics::Clients::Branch).to receive(:track_custom).with(
        global_id: user.global_id,
        event: 'First_DD',
        ip: ip_address
      )

      expect_any_instance_of(Analytics::Clients::Facebook).to(
        receive(:log_event).with(user: user, event_name: 'First_DD')
      )

      expect_any_instance_of(Analytics::Clients::Ga).to(
        receive(:log_event).with(user: user, event_name: 'First_DD')
      )
      expect { subject.track_direct_deposit(account: account) }.to change {
          AsyncClientEvent.last
        }
        .from(nil)
        .to(
          an_object_having_attributes(
            user: user,
            name: 'First_DD',
            target: 'firebase'
          )
        )
    end

    context 'user has another account w/DD' do
      let!(:preexisting) do
        create :account, first_direct_deposit_at: 1.minute.ago, owners: [user]
      end

      it 'does not track this event' do
        expect(Analytics::Clients::Branch).to_not receive(:track_custom)
        expect_any_instance_of(Analytics::Clients::Facebook).to_not(
          receive(:log_event)
        )
        expect_any_instance_of(Analytics::Clients::Ga).to_not(
          receive(:log_event)
        )
        expect { subject.track_direct_deposit(account: account) }.to_not(
          change { AsyncClientEvent.count }
        )
      end
    end
  end

  describe '#track_account_closed' do
    it 'calls the right services to track this event' do
      expect(Analytics::Clients::Branch).to receive(:track_custom).with(
        global_id: user.global_id,
        event: 'Closed_Account',
        ip: ip_address
      )

      expect_any_instance_of(Analytics::Clients::Facebook).to(
        receive(:log_event).with(user: user, event_name: 'Closed_Account')
      )

      expect_any_instance_of(Analytics::Clients::Ga).to(
        receive(:log_event).with(user: user, event_name: 'Closed_Account')
      )
      expect { subject.track_account_closed }.to change {
          AsyncClientEvent.last
        }
        .from(nil)
        .to(
          an_object_having_attributes(
            user: user,
            name: 'Closed_Account',
            target: 'firebase'
          )
        )
    end
  end

  describe '#track_linked_high_quality_account' do
    it 'calls the right services to track this event' do
      expect(Analytics::Clients::Branch).to receive(:track_custom).with(
        global_id: user.global_id,
        event: 'LinkedBalanceQualityHigh',
        ip: ip_address
      )

      expect_any_instance_of(Analytics::Clients::Facebook).to(
        receive(:log_event).with(
          user: user,
          event_name: 'LinkedBalanceQualityHigh'
        )
      )

      expect_any_instance_of(Analytics::Clients::Ga).to(
        receive(:log_event).with(
          user: user,
          event_name: 'LinkedBalanceQualityHigh'
        )
      )
      expect { subject.track_linked_high_quality_account }.to change {
          AsyncClientEvent.last
        }
        .from(nil)
        .to(
          an_object_having_attributes(
            user: user,
            name: 'LinkedBalanceQualityHigh',
            target: 'firebase'
          )
        )
    end
  end
end
