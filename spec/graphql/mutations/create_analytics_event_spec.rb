require 'rails_helper'

describe Mutations::CreateAnalyticsEvent do
  describe '#resolve' do
    context 'with an authenticated user' do
      let!(:user) { create(:user) }
      let(:ctx) { { current_user: user } }
      let(:subject) do
        described_class.new(object: nil, context: ctx, field: nil)
      end

      it 'expects a name at the minimum' do
        expect { subject.resolve }.to raise_error ArgumentError
        expect { subject.resolve(name: 'event') }.to_not raise_error
      end

      it 'creates an AnalyticsEvent record' do
        expect { subject.resolve(name: 'event') }.to change(
          AnalyticsEvent,
          :count
        ).by(1)
      end

      it 'defaults the target to system' do
        subject.resolve(name: 'event')
        expect(AnalyticsEvent.last.target).to eq 'system'
      end

      it 'sets the correct information if provided' do
        expect do
          subject.resolve(
            name: 'event',
            source: 'rspec',
            target: 'mixpanel',
            data: { foo: 'bar' }.to_json
          )
        end.to change(AnalyticsEvent, :count).by(1)
        event = AnalyticsEvent.last
        expect(event.name).to eq 'event'
        expect(event.source).to eq 'rspec'
        expect(event.target).to eq 'mixpanel'
        expect(event.data).to eq({ 'foo' => 'bar' })
      end
    end

    context 'without an authenticated user but a global id' do
      let(:subject) do
        described_class.new(object: nil, context: {}, field: nil)
      end
      let(:identity) { PfmIdentity.create.reload }

      it 'creates an analytics record for the global identity' do
        expect do
          subject.resolve(
            name: 'event',
            source: 'rspec',
            target: 'mixpanel',
            data: { foo: 'bar' }.to_json,
            global_id: identity.global_id
          )
        end.to change(AnalyticsEvent, :count).by(1)
        event = AnalyticsEvent.last
        expect(event.reportable_identity_id).to eq identity.id
        expect(event.name).to eq 'event'
        expect(event.source).to eq 'rspec'
        expect(event.target).to eq 'mixpanel'
        expect(event.data).to eq({ 'foo' => 'bar' })
      end

      it 'uses the global identity over the cookie when the cookie is set' do
        allow(subject).to receive(:global_id_cookie).and_return ('1234')
        expect do
          subject.resolve(name: 'event', global_id: identity.global_id)
        end.to change(AnalyticsEvent, :count).by(1)
        event = AnalyticsEvent.last
        expect(event.reportable_identity_id).to eq identity.id
      end

      it 'uses the cookie setting when global id isnt passed' do
        allow(subject).to receive(:global_id_cookie).at_least(2).times
          .and_return(identity.global_id)
        expect { subject.resolve(name: 'event') }.to change(
          AnalyticsEvent,
          :count
        ).by(1)
        event = AnalyticsEvent.last
        expect(event.reportable_identity_id).to eq identity.id
      end
    end
  end
end
