use bevy::prelude::*;

fn main() {
    App::new()
        .insert_resource(ClearColor(Color::BLACK))
        .add_plugins(DefaultPlugins)
        .add_systems(Startup, spawn_scene)
        .add_systems(Update, rotate_scene)
        .run();
}

#[derive(Reflect, Component)]
pub struct Rotate;

fn spawn_scene(mut commands: Commands, assets: Res<AssetServer>) {
    let lighthouse = assets.load("lighthouse.glb#Scene0");
    commands.spawn((
        PointLight {
            intensity: 100_000.0,
            shadows_enabled: true,
            ..default()
        },
        Transform::from_xyz(4.0, 8.0, 4.0),
    ));
    commands.spawn((
        SceneRoot(lighthouse),
        Transform::from_xyz(0.0, 0.0, 0.0),
        Rotate,
    ));
    commands.spawn((
        Camera3d::default(),
        Transform::from_xyz(-5.0, 2.0, -5.0).looking_at(Vec3::ZERO, Vec3::Y),
    ));
}

fn rotate_scene(mut query: Query<&mut Transform, With<Rotate>>) {
    for mut transform in &mut query {
        transform.rotate_y(0.005);
    }
}
