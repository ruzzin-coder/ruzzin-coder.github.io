// 3. Переключение статус-бара в режим iPhone X (переносит Control Center в правый верхний угол)
%hook _UIStatusBarVisualProvider_iOS
+ (Class)class {
    if (tweakEnabled) {
        return NSClassFromString(@"_UIStatusBarVisualProvider_Split58");
    }
    return %orig;
}
%end

// 4. Блокировка открытия Пункта управления снизу и разрешение нативного жеста сверху справа
%hook SBControlCenterController
- (BOOL)_shouldShowControlCenterFromBottomEdge {
    return tweakEnabled ? NO : %orig;
}

- (BOOL)_canShowControlCenterFromBottomEdge {
    return tweakEnabled ? NO : %orig;
}

- (BOOL)allowGestureForContentBelow:(id)arg1 {
    return tweakEnabled ? NO : %orig;
}

- (unsigned long long)presentingEdge {
    return tweakEnabled ? UIRectEdgeTop : %orig;
}
%end

// Блокируем нижний жест вызова шторки в менеджере жестов (актуально для iOS 15-16)
%hook SBSystemGestureManager
- (BOOL)isGestureWithTypeAllowed:(unsigned long long)type {
    // 14, 15, 16, 17, 18 — типы системных жестов CC снизу на разных версиях iOS
    if (tweakEnabled && (type >= 14 && type <= 18)) {
        return NO;
    }
    return %orig;
}
%end
