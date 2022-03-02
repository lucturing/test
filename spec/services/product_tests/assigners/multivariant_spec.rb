require 'rails_helper'

RSpec.describe ProductTests::Assigners::Multivariant do
  describe '#assign' do
    subject { described_class.new(test: test, participant: participant) }
    let!(:test) do
      create :product_test,
             assignment_method: :multivariant,
             variants: %w[a b c]
    end
    let!(:participant) { create :account }
    let(:test_counter) do
      Caching::GlobalCounter.new(scope: "ProductTests.Assignment.#{test.name}")
    end

    context 'when counter is unset' do
      it "assigns to the test's first variant" do
        expect { subject.assign }.to(
          change { participant.product_test_assignments.count }.by(1)
        )
        expect(participant.product_test_assignments.last).to have_attributes(
          variant: 'a'
        )
      end

      it 'increments the counter' do
        expect { subject.assign }.to change { test_counter.count }.by(1)
      end
    end

    context 'sequential assignments' do
      let(:participants) { create_list :account, 4 }
      it 'assigns each variant in rotation' do
        expect do
          participants.each do |pt|
            described_class.new(test: test, participant: pt).assign
          end
        end.to(
          change do
              participants.map do |p|
                p.reload.product_test_assignments.first&.variant
              end
            end
            .from([nil, nil, nil, nil])
            .to(%w[a b c a])
        )
      end
    end
  end
end
