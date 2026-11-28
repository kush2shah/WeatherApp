//
//  WeatherMainView.swift
//  WeatherApp
//
//  Created by Kush Shah on 1/24/26.
//

import SwiftUI

/// Identifiable wrapper for a selected day index, used as sheet item
struct SelectedDayIndex: Identifiable {
    let id: Int  // index into the forecasts array
}

/// Main weather display view
///
/// Adapts to the width it is given rather than the device: a single readable
/// column on phones and the iPhone Duo outer display, two columns when there
/// is room (iPhone Duo inner display, iPad). Sheet state lives here — not in
/// the cards — so folding/unfolding, which reflows the cards, never dismisses
/// an open sheet.
struct WeatherMainView: View {
    let weatherData: WeatherData
    @Binding var selectedSource: WeatherSource
    @State private var showComparison = false
    @State private var selectedDayIndex: SelectedDayIndex?
    @State private var contentWidth: CGFloat = 0
    @Environment(\.layoutMetrics) private var metrics
    let onRefreshSource: ((WeatherSource) async -> Void)?

    /// Minimum width for side-by-side columns (two ~350pt phone-width columns).
    private static let twoColumnMinWidth: CGFloat = 700
    /// Keeps a single column at a comfortable reading width on wide windows.
    private static let singleColumnMaxWidth: CGFloat = 640
    private static let twoColumnMaxWidth: CGFloat = 1200

    private var usesTwoColumns: Bool {
        contentWidth >= Self.twoColumnMinWidth
    }

    var body: some View {
        ScrollView {
            VStack(spacing: metrics.sectionSpacing) {
                header

                // Source picker (Glassy segment)
                if weatherData.availableSources.count > 1 {
                    Picker("Source", selection: $selectedSource) {
                        ForEach(weatherData.availableSources, id: \.self) { source in
                            Text(source.shortName).tag(source)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 520)
                    .padding(.horizontal, 24)
                }

                // Source error banner
                if !weatherData.sourceErrors.isEmpty, let onRefreshSource = onRefreshSource {
                    SourceErrorBanner(sourceErrors: weatherData.sourceErrors) { source in
                        Task {
                            await onRefreshSource(source)
                        }
                    }
                }

                if let weather = weatherData.weather(from: selectedSource) {
                    if usesTwoColumns {
                        HStack(alignment: .top, spacing: 0) {
                            VStack(spacing: metrics.sectionSpacing) {
                                currentCard(weather)
                                hourlyCard(weather)
                            }
                            .frame(maxWidth: .infinity)

                            VStack(spacing: metrics.sectionSpacing) {
                                dailyCard(weather)
                                compareButton
                            }
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        currentCard(weather)
                        hourlyCard(weather)
                        dailyCard(weather)
                        compareButton
                    }

                    // Attribution
                    WeatherAttributionView(source: selectedSource)
                        .padding(.bottom)
                }
            }
            .frame(maxWidth: usesTwoColumns ? Self.twoColumnMaxWidth : Self.singleColumnMaxWidth)
            .frame(maxWidth: .infinity)
            .padding(.bottom, metrics.isShort ? 12 : 20)
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { width in
            contentWidth = width
        }
        .sheet(isPresented: $showComparison) {
            ForecastComparisonView(weatherData: weatherData)
                .presentationSizing(.page)
                .presentationBackground(.ultraThinMaterial)
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $selectedDayIndex) { selected in
            if let weather = weatherData.weather(from: selectedSource) {
                DailyDetailView(
                    forecasts: Array(weather.daily.prefix(10)),
                    initialIndex: selected.id,
                    weatherData: weatherData
                )
                .presentationSizing(.page)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(.ultraThinMaterial)
            }
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(spacing: 4) {
            Text(weatherData.location.name)
                .font(.system(.title2, design: .rounded))
                .fontWeight(.semibold)
                .foregroundStyle(.primary)
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)

            Text("Updated \(weatherData.fetchedAt, style: .relative) ago")
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(.secondary)
        }
        .padding(.top, metrics.isShort ? 4 : 10)
    }

    private func currentCard(_ weather: SourcedWeatherInfo) -> some View {
        CurrentWeatherCard(
            weather: weather.current,
            sunrise: weatherData.todaySunrise(preferring: selectedSource),
            sunset: weatherData.todaySunset(preferring: selectedSource),
            timezone: weatherData.location.timezone
        )
    }

    private func hourlyCard(_ weather: SourcedWeatherInfo) -> some View {
        HourlyForecastCard(
            forecasts: weather.hourly,
            timezone: weatherData.location.timezone,
            sunrise: weatherData.todaySunrise(preferring: selectedSource),
            sunset: weatherData.todaySunset(preferring: selectedSource)
        )
    }

    private func dailyCard(_ weather: SourcedWeatherInfo) -> some View {
        DailyForecastCard(forecasts: weather.daily) { index in
            selectedDayIndex = SelectedDayIndex(id: index)
        }
    }

    @ViewBuilder
    private var compareButton: some View {
        if weatherData.availableSources.count > 1 {
            Button {
                showComparison = true
            } label: {
                HStack {
                    Image(systemName: "chart.xyaxis.line")
                    Text("Compare Sources")
                }
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .padding()
                .glassEffect(in: .rect(cornerRadius: 16))
            }
            .padding(.horizontal, 24)
        }
    }
}
