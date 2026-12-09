# vicinae-camera

vicinae-extension für macos, um die kamera anzuschauen und fotos zu machen. die vorschau öffnet sich als kleines fenster oben rechts und bleibt über anderen fenstern

in raycast ist die kamera schon nativ eingebaut, in vicinae gibt es das nicht. deshalb diese extension

## funktionen

- **open camera**: alle kameras anzeigen, vorschau öffnen, foto machen, standard-kamera festlegen
- **toggle camera preview**: vorschau der standard-kamera öffnen oder schließen
- **take photo**: foto machen, wird unter `~/Pictures/Vicinae Camera` gespeichert. den ordner kann man in den einstellungen ändern, er muss aber im home-ordner liegen

in der vorschau: `leertaste` macht ein foto, `m` spiegelt das bild, `esc` schließt

## aufbau

- `src/`: die vicinae-extension (typescript, react)
- `helper/`: kleine swift-app, die die vorschau anzeigt

die vorschau ist eine eigene app, weil vicinae selbst keinen kamerazugriff anfragen kann

## installation

```sh
./helper/build.sh ~/Applications/"Vicinae Camera.app"
npm install
npx vici build
```

danach vicinae neu starten. beim ersten öffnen fragt macos nach kamerazugriff
