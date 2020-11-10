# == Schema Information
#
# Table name: analytics_events
#
#  id                     :bigint           not null, primary key
#  data                   :jsonb
#  do_not_syndicate       :boolean          default(FALSE)
#  ip_address             :string
#  name                   :string           not null
#  processed_at           :datetime
#  source                 :string
#  target                 :string           default("system"), not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  reportable_identity_id :integer          not null
#
# Indexes
#
#  index_analytics_events_on_name                    (name)
#  index_analytics_events_on_reportable_identity_id  (reportable_identity_id)
#  index_analytics_events_on_source                  (source)
#
require 'rails_helper'

RSpec.describe AnalyticsEvent, type: :model do
  let(:user) { create(:user, pfm_user: create(:pfm_user)) }
  let(:identity) { create(:pfm_identity, source: user.pfm_user) }
  let(:event) do
    build(
      :analytics_event,
      name: 'overview-interaction', target: 'system', pfm_identity: identity
    )
  end

  describe '#enqueue_for_processing' do
    it 'is called on create' do
      expect(event).to receive(:enqueue_for_processing)
      event.save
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
