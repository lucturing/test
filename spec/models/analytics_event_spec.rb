# == Schema Information
#
# Table name: analytics_events
#
#  id                     :bigint           not null, primary key
#  data                   :jsonb            not null
#  duuid                  :string
#  ip_address             :string
#  name                   :string           not null
#  processed_at           :datetime
#  source                 :string
#  target                 :string           default("system"), not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  reportable_identity_id :integer
#  user_id                :integer
#
# Indexes
#
#  index_analytics_events_on_reportable_identity_id  (reportable_identity_id)
#  index_analytics_events_on_user_id                 (user_id)
#
require 'rails_helper'

RSpec.describe AnalyticsEvent, type: :model do
  let(:user) { create(:user, pfm_user: create(:pfm_user)) }
  let(:identity) { create(:pfm_identity, source: user.pfm_user) }
  let(:event) do
    build(
      :analytics_event,
      name: 'new-user-session',
      target: 'system',
      pfm_identity: identity,
      user: user
    )
  end

  describe '#enqueue_for_processing' do
    it 'is called on create' do
      expect(event).to receive(:enqueue_for_processing)
      event.save
    end
  end

  describe '#syndicate' do
    let(:name) { 'name' }
    let(:event) do
      create(
        :analytics_event,
        name: name,
        data: {},
        source: 'ios',
        target: 'system',
        user: user
      )
    end
    context 'partner offers' do
      let(:name) { 'partner-offer-interaction' }
      it 'proxies to the partner offers handler if it matches' do
        h = Analytics::Handlers::PartnerOffers.new(analytics_event: event)
        expect(h).to receive(:process)
        expect(Analytics::Handlers::PartnerOffers).to receive(:new).with(
          analytics_event: event
        ).and_return h
        event.syndicate
      end
    end
  end

  describe '#update_analytics_profile' do
    let(:data) { {} }
    let(:source) { 'ruby' }
    let(:event) do
      create(
        :analytics_event,
        name: name,
        data: data,
        source: source,
        target: 'system',
        pfm_identity: identity,
        user: user
      )
    end

    context 'primary sign-up event' do
      let(:name) { 'sign-up' }
      let(:data) { { path: 'primary' } }

      it 'updates the expected fields' do
        expect { event.update_analytics_profile }.to(
          change { user.analytics_profile.reload.signup_flow }
            .from(nil)
            .to('primary')
        )
      end
    end

    context 'invited sign-up event' do
      let(:name) { 'sign-up' }
      let(:data) { { path: 'invite' } }

      it 'updates the expected fields' do
        Timecop.freeze(Time.current.beginning_of_minute) do
          expect { event.update_analytics_profile }.to(
            change do
                user.analytics_profile.reload.values_at(
                  :signup_flow,
                  :claimed_invitation_at
                )
              end
              .from([nil, nil])
              .to(['invite', Time.current])
          )
        end
      end
    end

    context 'account creation event' do
      let(:name) { 'create-account' }
      let(:source) { 'android' }

      it 'updates the expected fields' do
        expect { event.update_analytics_profile }.to(
          change { user.analytics_profile.reload.signup_modality }
            .from(nil)
            .to('android')
        )
      end
    end

    context 'invitation send event' do
      let(:name) { 'partner-invite-sent' }

      it 'updates the expected fields' do
        Timecop.freeze(Time.current.beginning_of_minute) do
          expect { event.update_analytics_profile }.to(
            change { user.analytics_profile.reload.invited_partner_at }
              .from(nil)
              .to(Time.current)
          )
        end
      end
    end
  end

  describe '#user' do
    it 'returns the chained user object' do
      expect(event.user).to eq user
    end
  end

  describe '#set_default_source' do
    it 'is called on create' do
      expect(event).to receive(:set_default_source)
      event.save
    end

    it 'sets the source' do
      expect(event.source).to eq nil
      event.save
      expect(event.source).to eq 'ruby'
    end
  end

  describe '#trigger_data_prefetch' do
    it 'is called on create' do
      expect(event).to receive(:trigger_data_prefetch)
      event.save
    end

    it 'enqueues the prefetch job if the event name matches' do
      expect(Tasks::OverviewPrefetcherJob).to receive(:perform_later).with(
        id: user.id
      )
      event.save
    end

    it 'doesnt enqueue the job if the event name doesnt match' do
      event.name = 'blah'
      expect(Tasks::OverviewPrefetcherJob).to_not receive(:perform_later)
      event.save
    end
  end
end
