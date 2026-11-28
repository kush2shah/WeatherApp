//
//  ContentView.swift
//  WeatherApp
//
//  Created by Kush Shah on 1/24/26.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: WeatherViewModel?
    @State private var showSearch = false
    /// Whether the user has picked a location this session. Drives the detail
    /// column; deliberately *not* tied to navigation state so folding/unfolding
    /// (which collapses/expands the split view) never wipes the weather on screen.
    @State private var hasSelectedLocation = false
    /// Which column a collapsed split view (outer display / regular iPhones) shows.
    @State private var preferredCompactColumn: NavigationSplitViewColumn = .sidebar
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(
            columnVisibility: $columnVisibility,
            preferredCompactColumn: $preferredCompactColumn
        ) {
            LaunchView { location in
                Task {
                    await handleLocationSelection(location)
                }
            }
            .navigationSplitViewColumnWidth(min: 320, ideal: 360, max: 420)
        } detail: {
            weatherDestinationView
                .toolbar {
                    if hasSelectedLocation {
                        // Separate items (not one HStack) so the system can lay them
                        // out vertically under the status bar on iPhone Duo's inner display.
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                showSearch = true
                            } label: {
                                Label("Search", systemImage: "magnifyingglass")
                            }
                            .foregroundStyle(.primary)
                        }

                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                Task {
                                    await viewModel?.refresh()
                                }
                            } label: {
                                Label("Refresh", systemImage: "arrow.clockwise")
                            }
                            .foregroundStyle(.primary)
                            .disabled(viewModel?.isLoading == true)
                        }
                    }
                }
        }
        .navigationSplitViewStyle(.balanced)
        .measuringLayoutMetrics()
        .sheet(isPresented: $showSearch) {
            LocationSearchView(modelContext: modelContext) { location in
                Task {
                    await handleLocationSelection(location)
                }
            }
        }
        .onAppear {
            if viewModel == nil {
                viewModel = WeatherViewModel(modelContext: modelContext)
            }
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private var weatherDestinationView: some View {
        if let viewModel = viewModel, let weatherData = viewModel.weatherData,
           let selectedSource = viewModel.selectedSource {
            WeatherMainView(
                weatherData: weatherData,
                selectedSource: Binding(
                    get: { selectedSource },
                    set: { viewModel.selectedSource = $0 }
                ),
                onRefreshSource: { source in
                    await viewModel.refreshSource(source)
                }
            )
        } else if let error = viewModel?.error {
            errorView(error: error)
        } else if hasSelectedLocation {
            loadingView
        } else {
            ContentUnavailableView(
                "Choose a Location",
                systemImage: "cloud.sun",
                description: Text("Pick your current location or a saved city to see its forecast.")
            )
        }
    }

    @ViewBuilder
    private func errorView(error: Error) -> some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.yellow)

            Text("Something went wrong")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(.primary)

            Text(error.localizedDescription)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal)

            Button {
                Task {
                    await viewModel?.refresh()
                }
            } label: {
                Label("Try Again", systemImage: "arrow.clockwise")
                    .font(.headline)
                    .padding()
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .foregroundStyle(.primary)

            Spacer()
        }
    }

    private var loadingView: some View {
        VStack(spacing: 16) {
            Spacer()

            ProgressView()
                .controlSize(.large)

            Text("Loading weather...")
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(.secondary)

            Spacer()
        }
    }

    // MARK: - Actions

    private func handleLocationSelection(_ location: Location) async {
        // Clear the previous city's weather so it doesn't flash while the new one loads.
        if viewModel?.weatherData?.location.cacheLocationId != location.cacheLocationId {
            viewModel?.weatherData = nil
            viewModel?.selectedSource = nil
            viewModel?.error = nil
        }
        hasSelectedLocation = true
        preferredCompactColumn = .detail
        await viewModel?.fetchWeather(for: location)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [SavedLocation.self, CachedWeather.self, SearchHistory.self], inMemory: true)
}
