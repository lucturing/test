require 'rails_helper'

RSpec.describe Activity::Base do
  context 'with a fake class that inherits' do
    class Activity::FakeClassNoMethods < Activity::Base; end

    describe '#new' do
      it 'requires an activity argument' do
        expect{ Activity::FakeClassNoMethods.new }.to raise_error ArgumentError
        expect{ Activity::FakeClassNoMethods.new(activity_event: ActivityEvent.new) }.to_not raise_error
      end
    end

    describe '#process' do
      it 'raises an error if the inherited class doesnt implement it' do
        expect do
          Activity::FakeClassNoMethods.new(activity_event: ActivityEvent.new).process
        end.to raise_error NotImplementedError
      end
    end

    describe '#process_async' do
      it 'raises an error if the inherited class doesnt implement it' do
        expect do
          Activity::FakeClassNoMethods.new(activity_event: ActivityEvent.new).process_async
        end.to raise_error NotImplementedError
      end
    end
  end
end