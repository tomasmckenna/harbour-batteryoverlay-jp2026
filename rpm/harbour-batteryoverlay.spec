Name:       harbour-batteryoverlay

# >> macros
# << macros

%{!?qtc_qmake:%define qtc_qmake %qmake}
%{!?qtc_qmake5:%define qtc_qmake5 %qmake5}
%{!?qtc_make:%define qtc_make make}
%{?qtc_builddir:%define _builddir %qtc_builddir}
Summary:    Battery overlay
Version:    0.2.7
Release:    20
Group:      Qt/Qt
License:    WTFPL
URL:        https://github.com/CODeRUS/harbour-batteryoverlay
Source0:    %{name}-%{version}.tar.bz2
Requires:   sailfishsilica-qt5 >= 0.10.9
Requires:   /usr/bin/dconf
Requires:   nemo-qml-plugin-systemsettings
BuildRequires:  pkgconfig(sailfishapp) >= 1.0.2
BuildRequires:  pkgconfig(Qt5Core)
BuildRequires:  pkgconfig(Qt5DBus)
BuildRequires:  pkgconfig(Qt5Gui)
BuildRequires:  pkgconfig(Qt5Qml)
BuildRequires:  pkgconfig(Qt5Quick)
BuildRequires:  desktop-file-utils

%description
Displays the battery charge as a colored line above other windows.


%prep
%setup -q -n %{name}-%{version}

# >> setup
# << setup

%build
# >> build pre
# << build pre

%qtc_qmake5  \
    VERSION=%{version}

%qtc_make %{?_smp_mflags}

# >> build post
# << build post

%install
rm -rf %{buildroot}
# >> install pre
# << install pre
%qmake5_install

# >> install post
# << install post

desktop-file-install --delete-original       \
  --dir %{buildroot}%{_datadir}/applications             \
   %{buildroot}%{_datadir}/applications/*.desktop

# Ship the login hook so the sandboxed settings app needs no systemd access.
unitdir=%{buildroot}/usr/lib/systemd/user
install -D -m 644 rpm/%{name}.service "$unitdir/%{name}.service"
mkdir -p "$unitdir/user-session.target.wants"
ln -s ../%{name}.service "$unitdir/user-session.target.wants/%{name}.service"

%files
/usr/lib/systemd/user/%{name}.service
/usr/lib/systemd/user/user-session.target.wants/%{name}.service
%defattr(-,root,root,-)
%{_bindir}/%{name}
%{_datadir}/%{name}
%{_datadir}/applications/%{name}.desktop
%{_datadir}/icons/hicolor/86x86/apps/%{name}.png
# >> files
# << files

%changelog
* Fri Dec 18 2026 Battery Overlay contributors - 0.2.7-20
- Use BatteryStatus so the overlay loads on JP26 without ContextKit.

* Tue Dec 15 2026 Battery Overlay contributors - 0.2.7-19
- Add a per-user automatic startup switch and package the login service.

* Tue Dec 15 2026 Battery Overlay contributors - 0.2.7-18
- Preserve the Silica menu indicator and add a top offset.
- Extend side trim to 60 pixels while preserving existing calibration.


* Tue Dec 15 2026 Battery Overlay contributors - 0.2.7-17
- Remove the ambiguous first-person donation appeal from About.


* Tue Dec 15 2026 Battery Overlay contributors - 0.2.7-16
- Clarify that donations go to Coderus.

* Tue Dec 15 2026 Battery Overlay contributors - 0.2.7-15
- Add the JP26 credit while retaining the original About text.
- Document the source and the JP26 v0.1 changes.


* Tue Dec 15 2026 Battery Overlay contributors - 0.2.7-14
- Fill the inside of the notch and add side and bottom trim controls.


* Tue Dec 15 2026 Battery Overlay contributors - 0.2.7-13
- Clip the idle pull-down menu highlight in settings.

* Tue Dec 15 2026 Battery Overlay contributors - 0.2.7-12
- Replace charging limit dashes with a selectable color.
- Clarify when the battery bar appears.


* Tue Dec 15 2026 Battery Overlay contributors - 0.2.7-11
- Lock the shared QML file across separate Sailjail executable mounts.

* Tue Dec 15 2026 Battery Overlay contributors - 0.2.7-10
- Prevent simultaneous overlays when D-Bus registration is denied.


* Tue Dec 15 2026 Battery Overlay contributors - 0.2.7-9
- Show the active Sailfish charging limit with a dashed tail.


* Mon Dec 14 2026 Battery Overlay contributors - 0.2.7-8
- Bind charging colors to the reported battery charging state.


* Mon Dec 14 2026 Battery Overlay contributors - 0.2.7-7
- Reuse notch geometry and suspend unused orientation sensing.

* Mon Dec 14 2026 Battery Overlay contributors - 0.2.7-6
- Add an optional continuous battery line around the top cutout.


* Mon Dec 14 2026 Battery Overlay contributors - 0.2.7-5
- Exclude the display cutout from the top battery bar.


* Mon Dec 14 2026 Battery Overlay contributors - 0.2.7-4
- Remove obsolete ComboBox property access on Sailfish OS 5.2.

* Mon Dec 14 2026 Battery Overlay contributors - 0.2.7-3
- Handle D-Bus registration errors and log QML startup failures.

* Mon Dec 14 2026 Battery Overlay contributors - 0.2.7-2
- Package only the application executable under /usr/bin.
- Declare the Qt GUI and D-Bus build dependencies.
