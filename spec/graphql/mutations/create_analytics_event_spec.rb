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
        expect(ProductTestEvent.count).to eq 0
        event = AnalyticsEvent.last
        expect(event.name).to eq 'event'
        expect(event.source).to eq 'rspec'
        expect(event.target).to eq 'mixpanel'
        expect(event.data).to eq({ 'foo' => 'bar' })
      end

      context 'with product test' do
        let(:test) do
          create :product_test, :active, scope: :user, name: 'super-test-5000'
        end
        let!(:assignment) do
          create :product_test_assignment, participant: user, product_test: test
        end

        it 'creates a product test event if provided a product_test_name' do
          expect do
            subject.resolve(
              name: 'event',
              source: 'rspec',
              target: 'mixpanel',
              product_test_name: 'super-test-5000',
              data: { foo: 'bar', interaction: 'boop' }.to_json
            )
          end.to(change { ProductTestEvent.count })

          analytic_event = AnalyticsEvent.last
          expect(analytic_event).to have_attributes(
            name: 'event',
            source: 'rspec',
            target: 'mixpanel',
            data: {
              'foo' => 'bar',
              'interaction' => 'boop'
            }
          )
          test_event = ProductTestEvent.last
          expect(test_event).to have_attributes(
            product_test: test,
            participant: user,
            event: 'event',
            variant: assignment.variant,
            interaction: 'boop',
            data: {
              'foo' => 'bar',
              'interaction' => 'boop'
            }
          )
        end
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
        allow(subject).to receive(:global_id_cookie)
          .at_least(2)
          .times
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
